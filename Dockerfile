FROM ubuntu:26.04

ARG COMMIT_HASH=unknown
ENV COMMIT_HASH=${COMMIT_HASH}

RUN echo ${COMMIT_HASH} > /commit_hash

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Jerusalem

RUN apt-get update
RUN apt-get install -y sudo readline-common bash-completion rake pipx tzdata git
RUN ln -fs /usr/share/zoneinfo/UTC /etc/localtime && dpkg-reconfigure -f noninteractive tzdata




RUN groupmod -n me ubuntu && \
    usermod -l me -d /home/me -m -s /bin/zsh ubuntu && \
    echo 'me ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
USER me

# Where to clone the configs from: a git URL, or /localrepo.
# /localrepo needs the repository mounted during the build, see `rake dockerize`:
#   podman build -v "$PWD":/localrepo:ro --security-opt label=disable --build-arg CONFIGS_REPO=/localrepo .
ARG CONFIGS_REPO=https://github.com/haarcuba/configs.git

# the mounted repository belongs to another user, so git must be told to trust it
RUN git config --global --add safe.directory /localrepo/.git && \
    git clone "${CONFIGS_REPO}" ~/configs

WORKDIR /home/me/configs


RUN rake packages
RUN rake neovim
RUN rake ohmyzsh
RUN rake tmux
RUN rake tty-pinentry
RUN rake git_config
RUN rake prepush
RUN rake nvm
RUN /bin/zsh -c 'source ~/.zshrc && rake node'

ENV TERM=xterm-256color
CMD ["/bin/zsh"]

RUN pipx install python-lsp-server
RUN /usr/bin/zsh -c 'source ~/.zshrc && npm install -g typescript typescript-language-server'
RUN ~/nvim-linux-x86_64/bin/nvim --headless '+Lazy! install' '+qall'
RUN /usr/bin/zsh -c 'source ~/.zshrc && omz theme set dockerized'
