class Quickie < Formula
  desc "Ephemeral rooms for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.0.1/quicky-darwin-arm64-0.0.1"
      sha256 "9d1e9a84043fea2853982eeeda621137dbca88295120d64a704534cff6165e5c"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.0.1/quicky-darwin-amd64-0.0.1"
      sha256 "035e805e2379d76eeadbfc0d705bb642918b9c71c1b1ca4bc6eb4e582290cdc6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.0.1/quicky-linux-arm64-0.0.1"
      sha256 "f043b4e5e62a959fb9fb77e0d8736fe8a98d8af9be6d08489fda29882c9056dc"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.0.1/quicky-linux-amd64-0.0.1"
      sha256 "780b3b38d16720fa417474e55462a25ff0ebe3776ae12e641346afdf384a84b7"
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
