# CarinaeOS — Rasto: anota os comandos do terminal (hora, janela/aba e pasta) para o histórico do PC.
# Carregado pelo ~/.bashrc (bloco "CarinaeOS Rasto"). Só no seu computador; guarda até 72 horas.
# Em pausa (Rasto › Pausar a gravação) não anota nada. Um comando começado por espaço também não fica.
case $- in *i*) ;; *) return 0 2>/dev/null ;; esac
[ -n "${__RASTO_ATIVO:-}" ] && return 0
__RASTO_ATIVO=1
__rasto_dir="$HOME/.local/share/carinaeos/rasto"
__rasto_term=$(readlink "/proc/$PPID/exe" 2>/dev/null)
__rasto_ult=$(HISTTIMEFORMAT= builtin history 1 2>/dev/null)
__rasto_anotar() {
    local e=$? linha cmd
    linha=$(HISTTIMEFORMAT= builtin history 1 2>/dev/null)
    if [ -n "$linha" ] && [ "$linha" != "$__rasto_ult" ] && [ -d "$__rasto_dir" ] \
       && [ ! -e "$HOME/.config/carinaeos/rasto-pausa" ]; then
        cmd=${linha#"${linha%%[![:space:]]*}"}       # tira o número da história (só com o bash, sem programas)
        cmd=${cmd#"${cmd%%[!0-9]*}"}
        cmd=${cmd#\*}
        cmd=${cmd#"${cmd%%[![:space:]]*}"}
        cmd=${cmd//$'\t'/ }
        cmd=${cmd//$'\n'/ }
        case "$cmd" in ''|' '*) ;; *)
            printf '%(%s)T\t%s\t%s\t%s\t%s\n' -1 "$$" "$__rasto_term" "$PWD" "$cmd" >> "$__rasto_dir/terminal.tsv"
        esac
    fi
    __rasto_ult=$linha
    return $e
}
case ";${PROMPT_COMMAND:-};" in
    *";__rasto_anotar;"*) ;;
    *) PROMPT_COMMAND="__rasto_anotar${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
esac
