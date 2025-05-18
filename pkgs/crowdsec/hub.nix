{ pkgs, ... }:
pkgs.fetchFromGitHub {
  owner = "crowdsecurity";
  repo = "hub";
  rev = "2b9b5f3434557e6bdec673243a24701ca8e4807c";
  hash = "sha256-NleWxFiLr/oG1WBZ0Byq+GA+FsYSEAj48YNfLOXo31E=";
}
