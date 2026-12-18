#!/bin/bash
# Use the exact support scripts shipped with the pinned CPython artifact.
set -e
cd "$PROJECT_DIR"
export EXPANDED_CODE_SIGN_IDENTITY="${EXPANDED_CODE_SIGN_IDENTITY:--}"
source "$PROJECT_DIR/Vendor/Python.xcframework/build/utils.sh"
mkdir -p "$CODESIGNING_FOLDER_PATH/app"
rsync -a --delete --exclude='__pycache__' --exclude='*.pyc' "$PROJECT_DIR/app/" "$CODESIGNING_FOLDER_PATH/app/"
install_python "Vendor/Python.xcframework" app
mkdir -p "$CODESIGNING_FOLDER_PATH/app_packages"
rsync -a --delete --exclude='__pycache__' --exclude='*.pyc' "$PROJECT_DIR/Vendor/packages/" "$CODESIGNING_FOLDER_PATH/app_packages/"
install_site_packages "Vendor/Python.xcframework" app_packages
