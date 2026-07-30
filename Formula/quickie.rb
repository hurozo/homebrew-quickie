class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-darwin-arm64-0.1.0"
      sha256 "0461b57217df6c84214f165b3713e4737c25ab3f645bde7a5c3dfebca64bea49"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-darwin-amd64-0.1.0"
      sha256 "28a2f2e9630cf41bff9927ece07cf63cf192ce753cff921d96a2c01dd269b941"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-linux-arm64-0.1.0"
      sha256 "a889d3fb75eac8344e5ed6f6317b15544f9f21bcb9c59f413c92a7987f34bb72"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-linux-amd64-0.1.0"
      sha256 "a1cdef19c494402aa0a462a7321f06209cd112e0ca500f85c09bbd89ab0e0a09"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-codex-plugin-0.1.0.zip"
    sha256 "647adf5eed22a6a4ae308bdb821e75274f9af7c82d9587dc7fb2a59af5ba13b0"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.1.0/quickie-claude-plugin-0.1.0.zip"
    sha256 "e81c444c64c522726881d7b72f46e745487ceef57c9d59fd1f45af12b4775651"
  end

  def install
    binary_name =
      if OS.mac?
        Hardware::CPU.arm? ? "quickie-darwin-arm64-#{version}" : "quickie-darwin-amd64-#{version}"
      elsif OS.linux?
        Hardware::CPU.arm? ? "quickie-linux-arm64-#{version}" : "quickie-linux-amd64-#{version}"
      else
        odie "Unsupported platform for quickie"
      end

    source_binary = buildpath/binary_name
    odie "Expected prebuilt binary missing: #{source_binary}" unless source_binary.exist?

    bin.install source_binary => "quickie"
    chmod 0755, bin/"quickie"

    resource("codex-plugin").stage do
      # Homebrew enters the sole visible top-level directory ("skills") while
      # staging archives whose other top-level entries are dotfiles.
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/codex/.codex-plugin").install source_root/".codex-plugin/plugin.json"
      (pkgshare/"plugins/codex").install source_root/".mcp.json", source_root/"hooks", source_root/"skills"
    end
    resource("claude-plugin").stage do
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/claude/.claude-plugin").install source_root/".claude-plugin/plugin.json"
      (pkgshare/"plugins/claude").install source_root/".mcp.json", source_root/"skills"
    end
  end

  def caveats
    messages = []
    if (Pathname(Dir.home)/".codex").directory?
      messages << "Install or update the Codex plugin with:\n  quickie install --codex"
    end
    if (Pathname(Dir.home)/".claude").directory?
      messages << "Install or update the Claude Code plugin with:\n  quickie install --claude"
    end
    messages.join("\n\n")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quickie --version")
    assert_path_exists pkgshare/"plugins/codex/.codex-plugin/plugin.json"
    assert_path_exists pkgshare/"plugins/codex/hooks/hooks.json"
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
  end
end
