class Quickie < Formula
  desc "Ephemeral rooms for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"
  version "0.0.0"

  release_tag = "v#{version}"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/#{release_tag}/quicky-darwin-arm64-#{version}"
      sha256 "2c046b7ec78d3cbe8e4e7b6886601282c4d69162cd3a56e46cd714c48aa94e8c"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/#{release_tag}/quicky-darwin-amd64-#{version}"
      sha256 "37fab446c00e9e79cbed5b60a16784798897eb549eadaef8a0bbcef106b4d8e6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/#{release_tag}/quicky-linux-arm64-#{version}"
      sha256 "7affb040b1a410712854a0bf9ac5de1c0ad7cfeb5755c8a99847b5c95034436e"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/#{release_tag}/quicky-linux-amd64-#{version}"
      sha256 "fa1e808b5e0dc2618f15d254a2a5ca255c8da79e9b728b660a09b332e5dbda7d"
    end
  end

  def install
    binary_name =
      if OS.mac?
        Hardware::CPU.arm? ? "quicky-darwin-arm64-#{version}" : "quicky-darwin-amd64-#{version}"
      elsif OS.linux?
        Hardware::CPU.arm? ? "quicky-linux-arm64-#{version}" : "quicky-linux-amd64-#{version}"
      else
        odie "Unsupported platform for quickie"
      end

    source_binary = buildpath/binary_name
    odie "Expected prebuilt binary missing: #{source_binary}" unless source_binary.exist?

    bin.install source_binary => "quickie"
    chmod 0755, bin/"quickie"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quickie --version")
  end
end
