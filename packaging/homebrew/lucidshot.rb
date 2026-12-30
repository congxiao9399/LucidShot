cask "lucidshot" do
  version "1.1.0"
  sha256 :no_check # Replace with SHA256SUMS.txt digest from v1.1.0 release when submitting to homebrew-cask

  url "https://github.com/congxiao9399/LucidShot/releases/download/v#{version}/LucidShot-#{version}.dmg"
  name "LucidShot"
  desc "Ultra-lightweight native macOS screenshot, auto-zoom recording, OCR & AI vision studio"
  homepage "https://congxiao9399.github.io/LucidShot/"

  depends_on macos: ">= :sonoma"

  app "LucidShot.app"

  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-cr", "#{appdir}/LucidShot.app"],
                   sudo: false
  end

  zap trash: [
    "~/Library/Application Support/LucidShot",
    "~/Library/Preferences/io.github.congxiao9399.LucidShot.plist",
  ]
end
