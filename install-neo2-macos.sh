#!/bin/bash
#
# Neo2 Keyboard Layout Installation Script for macOS
#
# This script installs the Neo2 keyboard layout and configures Karabiner-Elements
# Source: https://git.neo-layout.org/neo/neo-layout.git
#
# Prerequisites:
# - macOS
# - git (installed via Homebrew or Xcode)
# - Karabiner-Elements (optional, for full layer support)
#

set -e

# Configuration
NEO_REPO="https://git.neo-layout.org/neo/neo-layout.git"
TEMP_DIR="${TMPDIR:-/tmp}/neo-layout-install-$$"
KEYBOARD_LAYOUTS_USER="$HOME/Library/Keyboard Layouts"
KEYBOARD_LAYOUTS_SYSTEM="/Library/Keyboard Layouts"
KARABINER_COMPLEX_MODS="$HOME/.config/karabiner/assets/complex_modifications"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default options
INSTALL_SYSTEM=false
INSTALL_KARABINER=true
VERBOSE=false

# Print functions
print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  Neo2 Keyboard Layout Installer${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
}

print_step() {
    echo -e "${GREEN}[*]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[i]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# Usage information
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Install the Neo2 keyboard layout on macOS with optional Karabiner-Elements configuration.

OPTIONS:
    -s, --system        Install system-wide (requires sudo)
    -u, --user          Install for current user only (default)
    -k, --no-karabiner  Skip Karabiner-Elements configuration
    -v, --verbose       Enable verbose output
    -h, --help          Show this help message

EXAMPLES:
    $0                  # Install for user with Karabiner config
    $0 --system         # Install system-wide with Karabiner config
    $0 --no-karabiner   # Install layout only, skip Karabiner

PREREQUISITES:
    - git (for cloning the repository)
    - Karabiner-Elements (optional, for full layer support)
      Install with: brew install --cask karabiner-elements

EOF
    exit 0
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -s|--system)
                INSTALL_SYSTEM=true
                shift
                ;;
            -u|--user)
                INSTALL_SYSTEM=false
                shift
                ;;
            -k|--no-karabiner)
                INSTALL_KARABINER=false
                shift
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
                usage
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                ;;
        esac
    done
}

# Check prerequisites
check_prerequisites() {
    print_step "Checking prerequisites..."

    # Check for macOS
    if [[ "$(uname)" != "Darwin" ]]; then
        print_error "This script is designed for macOS only."
        exit 1
    fi

    # Check for git
    if ! command -v git &> /dev/null; then
        print_error "git is not installed. Please install it with: brew install git"
        exit 1
    fi

    # Check for Karabiner-Elements if needed
    if [[ "$INSTALL_KARABINER" == true ]]; then
        if [[ ! -d "/Applications/Karabiner-Elements.app" ]] && [[ ! -d "$HOME/Applications/Karabiner-Elements.app" ]]; then
            print_warning "Karabiner-Elements is not installed."
            print_info "For full layer support (layers 4 & 6), install it with:"
            print_info "  brew install --cask karabiner-elements"
            echo ""
            read -p "Continue without Karabiner configuration? [Y/n] " -n 1 -r
            echo ""
            if [[ $REPLY =~ ^[Nn]$ ]]; then
                print_info "Exiting. Please install Karabiner-Elements first."
                exit 0
            fi
            INSTALL_KARABINER=false
        fi
    fi

    print_success "Prerequisites check passed."
}

# Clone the Neo repository
clone_repository() {
    print_step "Cloning Neo layout repository..."

    # Clean up any existing temp directory
    rm -rf "$TEMP_DIR"
    mkdir -p "$TEMP_DIR"

    if [[ "$VERBOSE" == true ]]; then
        git clone "$NEO_REPO" "$TEMP_DIR/neo-layout"
    else
        git clone --quiet "$NEO_REPO" "$TEMP_DIR/neo-layout"
    fi

    print_success "Repository cloned successfully."
}

# Install keyboard layout
install_layout() {
    local source_bundle="$TEMP_DIR/neo-layout/mac_osx/neo-layouts.bundle"
    local target_dir

    if [[ "$INSTALL_SYSTEM" == true ]]; then
        target_dir="$KEYBOARD_LAYOUTS_SYSTEM"
        print_step "Installing keyboard layout system-wide (requires sudo)..."
    else
        target_dir="$KEYBOARD_LAYOUTS_USER"
        print_step "Installing keyboard layout for current user..."
    fi

    # Check if source exists
    if [[ ! -d "$source_bundle" ]]; then
        print_error "Keyboard layout bundle not found in repository."
        print_error "Expected: $source_bundle"
        exit 1
    fi

    # Create target directory if it doesn't exist
    if [[ "$INSTALL_SYSTEM" == true ]]; then
        sudo mkdir -p "$target_dir"
    else
        mkdir -p "$target_dir"
    fi

    # Remove existing installation if present
    if [[ -d "$target_dir/neo-layouts.bundle" ]]; then
        print_info "Removing existing Neo2 layout installation..."
        if [[ "$INSTALL_SYSTEM" == true ]]; then
            sudo rm -rf "$target_dir/neo-layouts.bundle"
        else
            rm -rf "$target_dir/neo-layouts.bundle"
        fi
    fi

    # Copy bundle to target
    if [[ "$INSTALL_SYSTEM" == true ]]; then
        sudo cp -r "$source_bundle" "$target_dir/"
    else
        cp -r "$source_bundle" "$target_dir/"
    fi

    print_success "Keyboard layout installed to: $target_dir/neo-layouts.bundle"
}

# Install Karabiner configuration
install_karabiner() {
    if [[ "$INSTALL_KARABINER" != true ]]; then
        print_info "Skipping Karabiner-Elements configuration."
        return
    fi

    print_step "Installing Karabiner-Elements configuration..."

    local source_rules="$TEMP_DIR/neo-layout/mac_osx/neo_karabiner_rules.json"
    local target_file="$KARABINER_COMPLEX_MODS/neo2.json"

    # Check if source exists
    if [[ ! -f "$source_rules" ]]; then
        print_warning "Karabiner rules file not found in repository."
        print_warning "Expected: $source_rules"
        print_warning "Skipping Karabiner configuration."
        return
    fi

    # Create target directory if it doesn't exist
    mkdir -p "$KARABINER_COMPLEX_MODS"

    # Remove existing configuration if present
    if [[ -f "$target_file" ]]; then
        print_info "Removing existing Neo2 Karabiner configuration..."
        rm -f "$target_file"
    fi

    # Copy rules file
    cp "$source_rules" "$target_file"

    print_success "Karabiner rules installed to: $target_file"
}

# Clean up temporary files
cleanup() {
    print_step "Cleaning up temporary files..."
    rm -rf "$TEMP_DIR"
    print_success "Cleanup complete."
}

# Print post-installation instructions
print_instructions() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  Post-Installation Steps${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""

    echo -e "${GREEN}1. Activate the keyboard layout:${NC}"
    echo "   - Open System Settings (or System Preferences)"
    echo "   - Go to Keyboard > Input Sources"
    echo "   - Click '+' to add a new input source"
    echo "   - Search for 'German' or 'Deutsch'"
    echo "   - Select 'Deutsch (Neo 2)'"
    echo "   - Click 'Add'"
    echo ""

    if [[ "$INSTALL_KARABINER" == true ]]; then
        echo -e "${GREEN}2. Enable Karabiner-Elements rules:${NC}"
        echo "   - Open Karabiner-Elements"
        echo "   - Go to 'Complex Modifications' tab"
        echo "   - Click 'Add predefined rule'"
        echo "   - Find and enable the Neo2 rules:"
        echo "     - 'Neo2 mod 3 and 4 keys (Apple keyboards)'"
        echo "     - 'Neo2 layer 4'"
        echo "     - 'Neo2 layer 6'"
        echo ""
    fi

    echo -e "${GREEN}3. Optional - Set as default:${NC}"
    echo "   - In Input Sources, drag Neo2 to the top"
    echo "   - Or use keyboard shortcut to switch layouts"
    echo ""

    echo -e "${YELLOW}Note:${NC} You may need to log out and log back in"
    echo "for the keyboard layout to appear in System Settings."
    echo ""

    echo -e "${BLUE}Learn more about Neo2:${NC}"
    echo "   https://neo-layout.org/"
    echo ""
}

# Main execution
main() {
    print_header
    parse_args "$@"
    check_prerequisites
    clone_repository
    install_layout
    install_karabiner
    cleanup
    print_instructions

    print_success "Neo2 installation complete!"
}

# Run main function
main "$@"
