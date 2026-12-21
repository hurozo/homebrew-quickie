class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-darwin-arm64-0.5.4"
      sha256 "8938dbbc6818951fb20bb7471d3d2a00ea4b4c38157698de1c52a7f4aec10af3"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-darwin-amd64-0.5.4"
      sha256 "d4c08b586a55541f15ca63db9e7f6b0f6103a07f10f75f052620b02356b8e727"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-linux-arm64-0.5.4"
      sha256 "d0481848dce6ecafcb5652e0c5add8462a57085f5ddf5202301c870b4c8ef7c9"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-linux-amd64-0.5.4"
      sha256 "5b33a730adf2736e8183217585595b10aac72a46050cb88a06ac51683bfda1e7"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-codex-plugin-0.5.4.zip"
    sha256 "45c477cff9fc50a60cecc8be5dfbbdc26d45f399bc24c205fcd580e301daea10"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.4/quickie-claude-plugin-0.5.4.zip"
    sha256 "02bbac5d0c813903b16edb66d907b29472da5311f137306e8cc46b61b4a7f865"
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
    bin.install_symlink "quickie" => "quicky"

    resource("codex-plugin").stage do
      # Homebrew enters the sole visible top-level directory ("skills") while
      # staging archives whose other top-level entries are dotfiles.
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/codex/.codex-plugin").install source_root/".codex-plugin/plugin.json"
      (pkgshare/"plugins/codex").install source_root/".mcp.json", source_root/"skills"
    end
    resource("claude-plugin").stage do
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/claude/.claude-plugin").install source_root/".claude-plugin/plugin.json"
      (pkgshare/"plugins/claude").install source_root/".mcp.json", source_root/"skills"
    end
  end

  def caveats
    messages = []
    home = Pathname(Dir.home)
    if (home/".codex").directory? &&
       !(home/".codex/plugins/cache/personal/quickie").directory?
      messages << "Codex detected. Install the Quickie plugin with:\n  quickie install --codex"
    end
    if (home/".claude").directory? &&
       !(home/".claude/skills/quickie").directory?
      messages << "Claude Code detected. Install the Quickie plugin with:\n  quickie install --claude"
    end
    messages.join("\n\n")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quickie --version")
    assert_path_exists pkgshare/"plugins/codex/.codex-plugin/plugin.json"
    assert_match "--codex-push", (pkgshare/"plugins/codex/.mcp.json").read
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
    assert_match "--channel", (pkgshare/"plugins/claude/.mcp.json").read
    assert_predicate bin/"quicky", :symlink?
  end
end
