# MinimalDots Fish Configuration
set -g fish_greeting ""

# Muat warna otomatis dari Matugen
if test -f ~/.config/fish/colors.fish
    source ~/.config/fish/colors.fish
end

# Aktifkan Starship prompt jika terpasang
if type -q starship
    starship init fish | source
end

# Ikon file & folder di terminal menggunakan lsd (butuh Nerd Font)
if type -q lsd
    alias ls 'lsd --icon=auto'
    alias ll 'lsd -l --icon=auto'
    alias la 'lsd -la --icon=auto'
    alias lt 'lsd --tree --depth=2 --icon=auto'
end

# Tampilkan Fastfetch saat terminal interaktif dibuka
if status is-interactive; and type -q fastfetch
    fastfetch
end
