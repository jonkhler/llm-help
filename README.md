# llm-help

An oh-my-zsh plugin that translates natural language queries into shell commands using Claude AI. Ask for what you want in plain English, and get the right command instantly.

## Features

- **Natural Language to Shell**: Convert questions like "list all files modified in the last 7 days" into actual shell commands
- **Context-Aware**: Uses your recent command history to provide relevant, contextual suggestions
- **Edit Before Execute**: Commands are loaded into your input buffer for review/editing before execution
- **Smart Caching**: Caches responses to save API costs and improve speed (configurable TTL)
- **Rate Limiting**: Built-in rate limiting to prevent API abuse
- **Command Explanations**: Reverse mode - explain what a command does
- **Dry-Run Mode**: Preview commands without loading them into the buffer
- **Debug Mode**: Verbose output for troubleshooting
- **Configurable**: Customize the AI model, history depth, timeouts, and more

## Installation

### Quick Install (Recommended)

Run this one-liner to install:

```bash
curl -fsSL https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | bash
```

Or with wget:

```bash
wget -qO- https://raw.githubusercontent.com/jonkhler/llm-help/main/install.sh | bash
```

The script will:
- Clone the plugin to your oh-my-zsh custom directory
- Optionally add it to your plugins list
- Optionally configure your API key

### Manual Installation

1. Clone this repository into your oh-my-zsh custom plugins directory:
   ```bash
   git clone https://github.com/jonkhler/llm-help ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/llm-help
   ```

2. Add the plugin to your `.zshrc`:
   ```bash
   plugins=(... llm-help)
   ```

3. Set your Anthropic API key in `.zshrc`:
   ```bash
   export LLM_HELP_API_KEY='your-anthropic-api-key-here'
   ```

4. Restart your shell or reload configuration:
   ```bash
   source ~/.zshrc
   ```

### Updating

To update to the latest version:

```bash
llm-help-update
```

This will:
- Check for updates from GitHub
- Show you what's changed
- Update the plugin automatically
- Remind you to reload your shell

## Configuration

Add these environment variables to your `.zshrc` to customize behavior:

```bash
# Required
export LLM_HELP_API_KEY='your-api-key'

# Optional (defaults shown)
export LLM_HELP_MODEL='claude-sonnet-4-20250514'    # AI model to use
export LLM_HELP_HISTORY_COUNT='15'                  # Number of recent commands to include
export LLM_HELP_TIMEOUT='10'                        # API timeout in seconds
export LLM_HELP_CACHE_DIR="$HOME/.cache/llm-help"   # Cache directory
export LLM_HELP_CACHE_TTL='86400'                   # Cache TTL in seconds (24h)
export LLM_HELP_RATE_LIMIT='2'                      # Min seconds between API calls
export LLM_HELP_DEBUG='0'                           # Set to 1 for debug output
```

### Getting an API Key

1. Sign up at [Anthropic Console](https://console.anthropic.com/)
2. Navigate to API Keys section
3. Create a new API key
4. Add it to your `.zshrc` as shown above

## Usage

### Basic Command Translation

Use the `help` command (or short alias `h`) followed by your natural language query:

```bash
# Basic usage
help find all python files in this directory

# File operations
help list files larger than 100MB

# Git operations
help show commits from last week

# Process management
help kill process using port 3000

# Find and replace
help replace foo with bar in all js files

# Short alias
h count lines in all typescript files
```

The command will appear in your input buffer - press Enter to execute, or edit it first.

### Command Explanation

Use the `explain` command (or short alias `ex`) to understand what a command does:

```bash
# Explain a command
explain 'find . -name "*.pdf" -type f'

# Short alias
ex 'ps aux | grep node'
```

### Advanced Options

```bash
# Dry-run mode - see the command without loading it into buffer
help --dry-run find large files

# Debug mode - see detailed output for troubleshooting
help --debug list recent files

# Combine with explanation
explain 'tar -xzf archive.tar.gz'
```

## How It Works

1. You type a natural language query
2. The plugin checks the cache for a previous response
3. If not cached, it sends your query + recent command history to Claude API (with rate limiting)
4. Claude generates an appropriate shell command
5. The response is cached for future use
6. The command is loaded into your input buffer (using `print -z`)
7. You can review, edit, and execute with Enter

## Examples

```bash
# Command translation
$ help list all PDF files
Translating to shell command...
Command: find . -name "*.pdf" -type f
# Command appears in buffer, ready to execute

# Cached response (instant)
$ help list all PDF files
Command (cached): find . -name "*.pdf" -type f

# Dry-run mode
$ help --dry-run compress all images
Translating to shell command...
Command: for img in *.{jpg,jpeg,png}; do convert "$img" -quality 85 "compressed_$img"; done
(dry-run mode: command not loaded into buffer)

# Command explanation
$ explain 'du -sh */ | sort -rh | head -5'
Explaining command...
This command finds the 5 largest directories in the current location:
- du -sh */ : calculates disk usage for all directories
- sort -rh : sorts in reverse order by human-readable size
- head -5 : shows only the top 5 results
```

## Requirements

- [oh-my-zsh](https://ohmyz.sh/)
- zsh shell
- `curl` (usually pre-installed)
- Anthropic API key
- For JSON parsing (in order of preference):
  - `jq` (recommended - most reliable, install with `brew install jq`)
  - `perl` (usually pre-installed on macOS/Linux)
  - `python3` (fallback)
  - `grep`/`sed` (basic fallback)

## Troubleshooting

**Command not found**
- Ensure the plugin is added to your `.zshrc` plugins array
- Reload your shell: `source ~/.zshrc`

**API key error**
- Verify `LLM_HELP_API_KEY` is set: `echo $LLM_HELP_API_KEY`
- Check your API key is valid at [Anthropic Console](https://console.anthropic.com/)

**API timeout errors**
- Increase timeout: `export LLM_HELP_TIMEOUT='30'`
- Check your internet connection
- Verify API key has sufficient credits

**Rate limiting messages**
- Adjust rate limit: `export LLM_HELP_RATE_LIMIT='5'` (wait 5s between calls)
- This is normal and helps prevent API abuse

**Cache issues**
- Clear cache: `rm -rf ~/.cache/llm-help/`
- Adjust cache TTL: `export LLM_HELP_CACHE_TTL='3600'` (1 hour)

**Debug mode**
- Enable debug output: `help --debug your query`
- Or set globally: `export LLM_HELP_DEBUG='1'`

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see [LICENSE](LICENSE) file for details

## Acknowledgments

- Powered by [Anthropic's Claude API](https://www.anthropic.com/)
- Built for [oh-my-zsh](https://ohmyz.sh/)
