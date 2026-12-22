// CarinaeOS — Terminal Carinae (carinae-terminal): abas, temas do CarinaeOS, sem o Konsole.
//   carinae-terminal                       abre uma janela com a shell
//   carinae-terminal -e comando args…      corre um comando (compatível com x-terminal-emulator)
//   carinae-terminal --workdir PASTA       começa nesta pasta
//   carinae-terminal --hold                não fecha a aba quando o comando acaba
#include "terminal.h"

#include <QDir>
#include <QFile>
#include <QFileSystemWatcher>
#include <QGuiApplication>
#include <QIcon>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QJsonArray>
#include <QQuickStyle>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QSysInfo>
#include <QTextStream>
#include <QTimer>

// a aparência guardada em ~/.config/carinaeos/terminal.json (escrita pela "Aparência do terminal")
// e os dispositivos SSH em ~/.config/carinaeos/ssh-destinos.json (o ecrã de escolha de cada aba nova; as senhas
// não passam por aqui: ficam cifradas e quem as usa é o carinae-ssh)
class Configuracao : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap dados READ dados NOTIFY mudou)
    Q_PROPERTY(QVariantList destinos READ destinos NOTIFY destinosMudaram)
    Q_PROPERTY(QString esteComputador READ esteComputador CONSTANT)
public:
    explicit Configuracao(QObject *pai = nullptr) : QObject(pai) {
        m_pasta = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/carinaeos");
        m_ficheiro = m_pasta + QStringLiteral("/terminal.json");
        m_destinos = m_pasta + QStringLiteral("/ssh-destinos.json");
        QDir().mkpath(m_pasta);
        m_vigia.addPath(m_pasta);
        if (QFile::exists(m_ficheiro)) m_vigia.addPath(m_ficheiro);
        m_atraso.setSingleShot(true);
        m_atraso.setInterval(150);
        connect(&m_vigia, &QFileSystemWatcher::directoryChanged, &m_atraso, qOverload<>(&QTimer::start));
        connect(&m_vigia, &QFileSystemWatcher::fileChanged, &m_atraso, qOverload<>(&QTimer::start));
        connect(&m_atraso, &QTimer::timeout, this, &Configuracao::ler);
        ler();
    }
    QVariantMap dados() const { return m_dados; }
    QVariantList destinos() const { return m_listaDestinos; }
    QString esteComputador() const {
        return qEnvironmentVariable("USER", QStringLiteral("eu")) + QLatin1Char('@') + QSysInfo::machineHostName();
    }

    // grava a lista inteira (o QML muda-a e devolve-a): de uma vez, para nunca ficar meio escrita
    Q_INVOKABLE bool guardarDestinos(const QVariantList &lista) {
        QSaveFile f(m_destinos);
        if (!f.open(QIODevice::WriteOnly)) return false;
        f.write(QJsonDocument(QJsonArray::fromVariantList(lista)).toJson(QJsonDocument::Indented));
        if (!f.commit()) return false;
        m_listaDestinos = lista;
        emit destinosMudaram();
        return true;
    }

    // os Host do ~/.ssh/config (sem os que têm * ou ?), para os trazer para a lista
    Q_INVOKABLE QVariantList lerSshConfig() const {
        QVariantList r;
        QFile f(QDir::homePath() + QStringLiteral("/.ssh/config"));
        if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return r;
        QTextStream in(&f);
        QStringList nomes;
        QVariantMap atual;
        auto fechar = [&]() {
            for (const QString &n : nomes) {
                QVariantMap m = atual;
                m.insert(QStringLiteral("alias"), n);
                if (!m.contains(QStringLiteral("endereco"))) m.insert(QStringLiteral("endereco"), n);
                r.append(m);
            }
            nomes.clear();
            atual.clear();
        };
        static const QRegularExpression espaco(QStringLiteral("[\\s=]+"));
        while (!in.atEnd()) {
            const QString linha = in.readLine().trimmed();
            if (linha.isEmpty() || linha.startsWith(QLatin1Char('#'))) continue;
            const QStringList p = linha.split(espaco, Qt::SkipEmptyParts);
            const QString k = p.first().toLower();
            if (k == QLatin1String("host") || k == QLatin1String("match")) {
                fechar();
                if (k == QLatin1String("host"))
                    for (int i = 1; i < p.size(); ++i)
                        if (!p[i].contains(QLatin1Char('*')) && !p[i].contains(QLatin1Char('?')) && !p[i].startsWith(QLatin1Char('!')))
                            nomes << p[i];
            } else if (p.size() > 1) {
                if (k == QLatin1String("hostname")) atual.insert(QStringLiteral("endereco"), p[1]);
                else if (k == QLatin1String("user")) atual.insert(QStringLiteral("utilizador"), p[1]);
                else if (k == QLatin1String("port")) atual.insert(QStringLiteral("porta"), p[1].toInt());
            }
        }
        fechar();
        return r;
    }

    Q_INVOKABLE void novaJanela(const QString &pasta) {
        QProcess::startDetached(QCoreApplication::applicationFilePath(), {QStringLiteral("--workdir"), pasta});
    }
    Q_INVOKABLE void abrir(const QString &programa, const QStringList &args) { QProcess::startDetached(programa, args); }

signals:
    void mudou();
    void destinosMudaram();

private:
    void ler() {
        lerDestinos();
        if (QFile::exists(m_ficheiro) && !m_vigia.files().contains(m_ficheiro)) m_vigia.addPath(m_ficheiro);
        QFile f(m_ficheiro);
        QVariantMap novo;
        if (f.open(QIODevice::ReadOnly)) novo = QJsonDocument::fromJson(f.readAll()).object().toVariantMap();
        if (novo != m_dados) {
            m_dados = novo;
            emit mudou();
        }
    }
    void lerDestinos() {
        if (QFile::exists(m_destinos) && !m_vigia.files().contains(m_destinos)) m_vigia.addPath(m_destinos);
        QFile f(m_destinos);
        QVariantList novo;
        if (f.open(QIODevice::ReadOnly)) novo = QJsonDocument::fromJson(f.readAll()).array().toVariantList();
        if (novo != m_listaDestinos) {
            m_listaDestinos = novo;
            emit destinosMudaram();
        }
    }
    QString m_pasta, m_ficheiro, m_destinos;
    QVariantList m_listaDestinos;
    QVariantMap m_dados;
    QFileSystemWatcher m_vigia;
    QTimer m_atraso;
};

int main(int argc, char **argv) {
    QQuickStyle::setStyle(QStringLiteral("Fusion"));
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("carinae-terminal"));
    app.setApplicationDisplayName(QStringLiteral("Carinae Terminal"));
    app.setDesktopFileName(QStringLiteral("carinaeos-terminal"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("carinaeos-terminal"), QIcon::fromTheme(QStringLiteral("utilities-terminal"))));

    QStringList comando;
    QString pasta = QDir::currentPath();
    QString titulo;
    bool manter = false;
    const QStringList a = app.arguments();
    for (int i = 1; i < a.size(); ++i) {
        const QString &x = a[i];
        if (x == QLatin1String("-e") || x == QLatin1String("-x") || x == QLatin1String("--")) { comando = a.mid(i + 1); break; }
        if ((x == QLatin1String("--workdir") || x == QLatin1String("-w") || x == QLatin1String("--working-directory")) && i + 1 < a.size()) pasta = a[++i];
        else if (x.startsWith(QLatin1String("--working-directory="))) pasta = x.mid(20);
        else if ((x == QLatin1String("-T") || x == QLatin1String("--title")) && i + 1 < a.size()) titulo = a[++i];
        else if (x == QLatin1String("--hold") || x == QLatin1String("--noclose") || x == QLatin1String("-hold")) manter = true;
        else if (x == QLatin1String("--help") || x == QLatin1String("-h")) {
            fputs("carinae-terminal [--workdir PASTA] [--hold] [-T TÍTULO] [-e COMANDO ARGS…]\n", stdout);
            return 0;
        }
    }
    if (pasta.isEmpty() || !QDir(pasta).exists()) pasta = QDir::homePath();

    qmlRegisterType<Terminal>("CarinaeOS.Terminal", 1, 0, "Terminal");
    Configuracao cfg;
    QQmlApplicationEngine motor;
    motor.rootContext()->setContextProperty(QStringLiteral("configuracao"), &cfg);
    motor.rootContext()->setContextProperty(QStringLiteral("comandoInicial"), comando);
    motor.rootContext()->setContextProperty(QStringLiteral("pastaInicial"), pasta);
    motor.rootContext()->setContextProperty(QStringLiteral("tituloInicial"), titulo);
    motor.rootContext()->setContextProperty(QStringLiteral("manterInicial"), manter);
    motor.load(QUrl(QStringLiteral("qrc:/terminal/Main.qml")));
    if (motor.rootObjects().isEmpty()) return 1;
    return app.exec();
}

#include "main.moc"
