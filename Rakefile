require './rake/packages'

def sudo
  if `whoami`.strip == 'root'
    ''
  else
    'sudo'
  end
end

def distro
  release_text = File.read "/etc/os-release"
  if release_text.include? 'Fedora'
    return :fedora
  elsif release_text.include? 'Ubuntu'
    return :ubuntu
  else
    raise "cannot figure out operating system"
  end
end

desc "install OS level packages"
task :packages do
  install_packages 
end

desc "setup oh-my-zsh"
task :ohmyzsh do
    sh "curl -fsSL https://raw.github.com/robbyrussell/oh-my-zsh/master/tools/install.sh | sh"
    cp 'zsh/.zshrc', "#{Dir.home}/.zshrc" 
    sh 'sudo chsh -s $(which zsh) $(whoami)'
    cp 'zsh/haarcuba.zsh-theme',   "#{Dir.home}/.oh-my-zsh/themes/"
    cp 'zsh/dockerized.zsh-theme', "#{Dir.home}/.oh-my-zsh/themes/"
    cp 'zsh/key-bindings.zsh', Dir.home
    cp 'zsh/completion.zsh', Dir.home
    ln_s "#{Dir.pwd}/zsh/plugins/haarcuba", "#{Dir.home}/.oh-my-zsh/custom/plugins/"
    ln_s "#{Dir.pwd}/zsh/plugins/claude", "#{Dir.home}/.oh-my-zsh/custom/plugins/"
end

desc "setup neovim"
task :neovim do
    nvim_install_dir = "#{Dir.home}/nvim-linux-x86_64"
    unless Dir.exist?(nvim_install_dir)
      sh "tar -xzf #{Dir.pwd}/vim/neovim/nvim-linux-x86_64.tar.gz -C #{Dir.home}"
    else
      puts "Neovim already installed at #{nvim_install_dir}, skipping extraction"
    end

    # Setup config files (using lazy.nvim - plugins install automatically on first launch)
    mkdir_p "#{Dir.home}/.config/nvim"
    ln_s "#{Dir.pwd}/vim/neovim/init.lua", "#{Dir.home}/.config/nvim/"
    ln_s "#{Dir.pwd}/vim/neovim/lua", "#{Dir.home}/.config/nvim/"
    cp_r 'vim/.vim/colors',  "#{Dir.home}/.config/nvim"
end

desc "make gpg use TTY for passwords instead of annoying GUI"
task :"tty-pinentry" do
  case distro
  when :ubuntu
    sh "#{sudo} apt-get install pinentry-tty -y"
    sh "#{sudo} update-alternatives --config pinentry"
  when :fedora
    sh "#{sudo} dnf install -y pinentry-tty"
    mkdir_p "#{Dir.home}/.gnupg"
    open("#{Dir.home}/.gnupg/gpg-agent.conf", 'a') do |f|
      f.write "pinentry-program /usr/bin/pinentry-tty\n"
    end
  end
end

desc "setup tmux"
task :tmux do
    cp 'tmux/.tmux.conf', Dir.home
    mkdir_p "#{Dir.home}/.tmux/plugins"
    sh "git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm"
    puts File.read 'tmux/README.md'
end

desc "git configs"
task :git_config do
  sh "git config --global alias.remaster 'branch -f master origin/master'"
  sh "git config --global alias.fp 'push --force-with-lease'"
  sh "git config --global rerere.enabled true"
  sh "git config --global init.defaultBranch master"
end

desc "make AMI"
task :ami do
  sh "packer init ./pinuk_ami.pkr.hcl"
  sh "packer build ./pinuk_ami.pkr.hcl"
end

desc "setup prepush script"
task :prepush do
  cp "pre-push", Dir.home
end

desc "configure ptpython"
task :ptpython do
  destination_directory = "#{Dir.home}/.config/ptpython"
  mkdir_p destination_directory
  cp "ptpython/config.py", "#{destination_directory}/config.py"
  cp "ptpython/sync.py", Dir.home
end

desc "install nvm (Node Version Manager)"
task :nvm do
  nvm_dir = "#{Dir.home}/.nvm"
  unless Dir.exist?(nvm_dir)
    sh "curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash"
  else
    puts "nvm already installed at #{nvm_dir}, skipping installation"
  end
end

desc "install latest stable node version using nvm"
task :node => :nvm do
  sh ". #{Dir.home}/.nvm/nvm.sh && nvm install --lts && nvm use --lts"
end

desc "make a workstation docker image (CONFIGS_REPO=/localrepo to clone from this local repo, or a git URL)"
task :dockerize do
  configs_repo = ENV['CONFIGS_REPO']
  repo_args = configs_repo ? "--build-arg CONFIGS_REPO=#{configs_repo} " : ""
  # label=disable lets the build read the mount under SELinux (Fedora)
  repo_args += "-v #{Dir.pwd}:/localrepo:ro --security-opt label=disable " if configs_repo == '/localrepo'
  commit_hash = `git rev-parse HEAD`.strip.slice(0, 7)
  sh "podman build --no-cache --progress=plain --build-arg COMMIT_HASH=#{commit_hash} #{repo_args}-t haarcuba/workstation:#{commit_hash} ."
end

def random_hostname
  hex = format('%04x', rand(0x10000))
  "WorkStation-#{hex}"
end

desc "run a development workstation in a container (IMAGE=... to run a specific image)"
task :runws do
  image = ENV.fetch('IMAGE', 'docker.io/haarcuba/workstation:latest')
  hostname = random_hostname
  puts "Starting container with hostname: #{hostname}"
  sh "podman run --rm -it --userns=keep-id --name #{hostname} --hostname #{hostname} -v #{Dir.pwd}:/host #{image}"
end

desc "run all tasks on a fresh machine"
task :all => [ :packages, :neovim, :ohmyzsh, :tmux, :"tty-pinentry", :git_config, :prepush, :nvm, :node ]
