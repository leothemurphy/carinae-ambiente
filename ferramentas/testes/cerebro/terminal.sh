# CarinaeOS — Cérebro: anota os comandos do terminal (hora, janela/aba e pasta) para o histórico do PC.
# Carregado pelo ~/.bashrc (bloco "CarinaeOS Cérebro"). Só no seu computador; guarda até 72 horas.
# Em pausa (Cérebro › Pausar a gravação) não anota nada. Um comando começado por espaço também não fica.
case $- in *i*) ;; *) return 0 2>/dev/null ;; esac
[ -n "${__CEREBRO_ATIVO:-}" ] && return 0
__CEREBRO_ATIVO=1
__cerebro_dir="$HOME/.local/share/carinaeos/cerebro"
__cerebro_term=$(readlink "/proc/$PPID/exe" 2>/dev/null)
__cerebro_ult=$(HISTTIMEFORMAT= builtin history 1 2>/dev/null)
__cerebro_anotar() {
    local e=$? linha cmd
    linha=$(HISTTIMEFORMAT= builtin history 1 2>/dev/null)
    if [ -n "$linha" ] && [ "$linha" != "$__cerebro_ult" ] && [ -d "$__cerebro_dir" ] \
       && [ ! -e "$HOME/.config/carinaeos/cerebro-pausa" ]; then
        cmd=${linha#"${linha%%[![:space:]]*}"}       # tira o número da história (só com o bash, sem programas)
        cmd=${cmd#"${cmd%%[!0-9]*}"}
        cmd=${cmd#\*}
        cmd=${cmd#"${cmd%%[![:space:]]*}"}
        cmd=${cmd//$'\t'/ }
        cmd=${cmd//$'\n'/ }
        case "$cmd" in ''|' '*) ;; *)
            printf '%(%s)T\t%s\t%s\t%s\t%s\n' -1 "$$" "$__cerebro_term" "$PWD" "$cmd" >> "$__cerebro_dir/terminal.tsv"
        esac
    fi
    __cerebro_ult=$linha
    return $e
}
case ";${PROMPT_COMMAND:-};" in
    *";__cerebro_anotar;"*) ;;
    *) PROMPT_COMMAND="__cerebro_anotar${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
esac
