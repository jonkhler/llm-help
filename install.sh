#!/bin/sh
# Quick installation script for llm-help oh-my-zsh plugin
# Usage: curl -fsSL https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | sh
# Or:    wget -qO- https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | sh

set -e

PLUGIN_NAME="llm-help"
PLUGIN_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$PLUGIN_NAME"
GITHUB_REPO="https://github.com/jonkhler/llm-help"
RAW_URL="https://raw.githubusercontent.com/jonkhler/llm-help/main"

echo "📦 Installing $PLUGIN_NAME plugin for oh-my-zsh..."
echo ""

# Check if oh-my-zsh is installed
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    echo "❌ Error: oh-my-zsh not found"
    echo "Please install oh-my-zsh first: https://ohmyz.sh/"
    exit 1
fi

# Check if git is available (preferred method)
if command -v git &> /dev/null; then
    echo "Using git to install plugin..."
    if [[ -d "$PLUGIN_DIR" ]]; then
        echo "⚠️  Plugin directory already exists. Checking..."
        cd "$PLUGIN_DIR"

        # Check if this is our repo
        if git remote get-url origin 2>/dev/null | grep -q "jonkhler/llm-help"; then
            echo "Updating existing installation..."
            git pull
        else
            echo "Found incompatible directory. Removing and reinstalling..."
            cd ..
            rm -rf "$PLUGIN_DIR"
            git clone "$GITHUB_REPO.git" "$PLUGIN_DIR"
        fi
    else
        git clone "$GITHUB_REPO.git" "$PLUGIN_DIR"
    fi
else
    # Fallback to curl
    echo "Using curl to install plugin..."
    mkdir -p "$PLUGIN_DIR"

    # Download the plugin file
    if command -v curl &> /dev/null; then
        curl -fsSL "$RAW_URL/llm-help.plugin.zsh" -o "$PLUGIN_DIR/llm-help.plugin.zsh"
    elif command -v wget &> /dev/null; then
        wget -q "$RAW_URL/llm-help.plugin.zsh" -O "$PLUGIN_DIR/llm-help.plugin.zsh"
    else
        echo "❌ Error: Neither git, curl, nor wget found"
        echo "Please install one of these tools first"
        exit 1
    fi
fi

echo "✅ Plugin files installed at: $PLUGIN_DIR"

# Check if plugin is already in .zshrc
ZSHRC="$HOME/.zshrc"
if grep -q "plugins=.*$PLUGIN_NAME" "$ZSHRC" 2>/dev/null; then
    echo "✅ Plugin already enabled in .zshrc"
else
    echo ""
    echo "📝 To enable the plugin, add it to your .zshrc plugins array:"
    echo "   plugins=(... $PLUGIN_NAME)"
    echo ""

    # Only prompt if running interactively
    if [[ -t 0 ]]; then
        read -p "Would you like me to add it automatically? (y/N) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            # Backup .zshrc
            cp "$ZSHRC" "$ZSHRC.backup.$(date +%Y%m%d_%H%M%S)"

            # Add plugin to plugins array
            if grep -q "^plugins=(" "$ZSHRC"; then
                # Replace plugins=(...) with plugins=(... llm-help)
                sed -i.bak "s/plugins=(\(.*\))/plugins=(\1 $PLUGIN_NAME)/" "$ZSHRC"
                rm -f "$ZSHRC.bak"  # Remove sed backup file
                echo "✅ Plugin added to .zshrc (backup created)"
            else
                echo "⚠️  Could not find plugins array in .zshrc"
                echo "   Please add manually: plugins=(... $PLUGIN_NAME)"
            fi
        fi
    fi
fi

# Prompt for API key
echo ""
echo "🔑 Configuration:"
if [[ -n "$LLM_HELP_API_KEY" ]]; then
    echo "✅ LLM_HELP_API_KEY is already set"
else
    echo "⚠️  API key not set. You'll need to add it to your .zshrc:"
    echo "   export LLM_HELP_API_KEY='sk-ant-your-key-here'"
    echo ""

    # Only prompt if running interactively
    if [[ -t 0 ]]; then
        read -p "Enter your Anthropic API key (or press Enter to skip): " api_key
        if [[ -n "$api_key" ]]; then
            echo "" >> "$ZSHRC"
            echo "# LLM Help Plugin Configuration" >> "$ZSHRC"
            echo "export LLM_HELP_API_KEY='$api_key'" >> "$ZSHRC"
            echo "✅ API key added to .zshrc"
        fi
    else
        echo "   (Skipping API key prompt in non-interactive mode)"
    fi
fi

echo ""
echo "🎉 Installation complete!"
echo ""
echo "Next steps:"
echo "  1. Open a NEW zsh shell (or restart your terminal)"
echo "     Note: Run 'zsh' if you're not already in zsh"
echo "  2. Get your API key at: https://console.anthropic.com/"
echo "  3. Try: help list all PDF files"
echo "  4. Try: explain 'find . -name \"*.txt\"'"
echo ""
echo "⚠️  Important: You must start a NEW zsh shell for the plugin to work."
echo "              Simply running 'source ~/.zshrc' in this shell won't work!"
echo ""
echo "Documentation: $GITHUB_REPO"
echo ""
echo "Optional configuration (add to .zshrc):"
echo "  export LLM_HELP_MODEL='claude-sonnet-4-20250514'"
echo "  export LLM_HELP_CACHE_TTL='86400'  # Cache for 24 hours"
echo "  export LLM_HELP_TIMEOUT='10'       # API timeout in seconds"
