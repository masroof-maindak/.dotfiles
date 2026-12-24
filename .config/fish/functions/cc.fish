function cc
    if not systemctl is-active --quiet docker
        sudo systemctl start docker; or return
    end
    docker run --rm -it \
        -e TERM=xterm-256color \
        -e COLORTERM=truecolor \
        -v "$PWD:$PWD" \
        -w "$PWD" \
        -v "$CLAUDE_CONFIG_DIR:$CLAUDE_CONFIG_DIR" \
        -v "$HOME/.claude.json:$HOME/.claude.json" \
        -e HOME="$HOME" \
        -e CLAUDE_CONFIG_DIR="$CLAUDE_CONFIG_DIR" \
        claude-code $argv
end
