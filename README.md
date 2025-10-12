# llm-help

An oh-my-zsh plugin that translates natural language queries into shell commands using Claude AI. Ask for what you want in plain English, and get the right command instantly.

## Features

- **Natural Language to Shell**: Convert questions like "list all files modified in the last 7 days" into actual shell commands
- **Context-Aware**: Uses your recent command history to provide relevant, contextual suggestions
- **Edit Before Execute**: Commands are loaded into your input buffer for review/editing before execution
- **Configurable**: Customize the AI model, history depth, and more

## Installation

### Via Oh-My-Zsh (Recommended)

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

### Using the Install Script

Alternatively, you can use the provided install script:

```bash
chmod +x install.sh
./install.sh
```

The script will:
- Create the plugin in your oh-my-zsh custom directory
- Optionally add it to your plugins list
- Prompt for your API key configuration

## Configuration

Add these environment variables to your `.zshrc` to customize behavior:

```bash
# Required
export LLM_HELP_API_KEY='your-api-key'

# Optional (defaults shown)
export LLM_HELP_MODEL='claude-sonnet-4-20250514'
export LLM_HELP_HISTORY_COUNT='15'
```

### Getting an API Key

1. Sign up at [Anthropic Console](https://console.anthropic.com/)
2. Navigate to API Keys section
3. Create a new API key
4. Add it to your `.zshrc` as shown above

## Usage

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

## How It Works

1. You type a natural language query
2. The plugin sends your query + recent command history to Claude API
3. Claude generates an appropriate shell command
4. The command is loaded into your input buffer (using `print -z`)
5. You can review, edit, and execute with Enter

## Examples

```bash
$ help list all PDF files
Command: find . -name "*.pdf" -type f
# Command appears in buffer, ready to execute

$ help compress all images in current folder
Command: for img in *.{jpg,jpeg,png}; do convert "$img" -quality 85 "compressed_$img"; done
# Review and press Enter to run

$ help show top 5 largest directories
Command: du -sh */ | sort -rh | head -5
# Edit if needed, then execute
```

## Requirements

- [oh-my-zsh](https://ohmyz.sh/)
- zsh shell
- `curl` (usually pre-installed)
- Anthropic API key
- One of: `perl`, `python3`, or `grep`/`sed` for JSON parsing

## Troubleshooting

**Command not found**
- Ensure the plugin is added to your `.zshrc` plugins array
- Reload your shell: `source ~/.zshrc`

**API key error**
- Verify `LLM_HELP_API_KEY` is set: `echo $LLM_HELP_API_KEY`
- Check your API key is valid at [Anthropic Console](https://console.anthropic.com/)

**No response from API**
- Check your internet connection
- Verify API key has sufficient credits
- Try with verbose curl output: add `-v` flag in the plugin code

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see [LICENSE](LICENSE) file for details

## Acknowledgments

- Powered by [Anthropic's Claude API](https://www.anthropic.com/)
- Built for [oh-my-zsh](https://ohmyz.sh/)
