# n8n News Aggregator

An automated n8n workflow that curates, summarizes, and delivers the latest tech news directly to your Discord server.
This system leverages AI to digest articles from Dev.to, providing concise summaries so you can stay updated without the noise.

## 🚀 How It Works

1.  **Source**: Fetches the latest articles from the [Dev.to RSS Feed](https://dev.to/feed).
2.  **Filter**: Processes the top 5 most recent articles.
3.  **Analyze**: Uses **OpenRouter** (Model: `z-ai/glm-4.5-air:free`) to generate a 2-sentence "direct" resume of the content.
4.  **Deliver**: posts the AI-generated summary along with the article link to a configured **Discord Webhook**.

## 🛠️ Prerequisites

To run this workflow, you need:

- **[n8n](https://n8n.io/)**: Installed and running (Docker recommended).
- **OpenRouter Account**: API Key for accessing the LLM.
- **Discord Server**: A webhook URL to post the news.

## ⚙️ Configuration

Set up the following credentials in your n8n instance:

1.  **OpenRouter API**: Create a credential named `OpenRouter account` with your API key.
2.  **Discord Webhook**: Create a credential named `Discord Webhook account` with your webhook URL.

## 📥 Setup Guide

Follow these steps to get the workflow up and running:

1.  **Clone the Repository**:

    ```bash
    git clone https://github.com/damarbob/n8nNewsAggregator.git
    cd n8n-news-aggregator
    ```

2.  **Configure Environment**:
    Copy the example environment file and update it with your details.

    ```bash
    cp .env.example .env
    ```

    Open `.env` and set:

    - `CONTAINER_NAME`: The name of your running n8n Docker container.
    - `WORKFLOW_ID`: The ID of the workflow you want to manage.
      > **Note**: This repository includes a pre-configured workflow with ID `3WcYx7mL_siFQnEeQUXkk`. Use this ID if you are restoring from the provided file.

3.  **Import Workflow**:
    Run the restore script to load the included news aggregator workflow into your n8n instance:
    - **Windows**: `.\restore.ps1`
    - **Linux/Mac**: `./restore.sh`

## 📦 Backup & Maintenance

**Optional**: This repository includes a backup system to help you version-control your own workflow modifications or keep your data safe.

### Backup

Run the backup script to export workflows and redact sensitive data (like emails).

- **Windows**: `.\backup.ps1`
- **Linux/Mac**: `./backup.sh`

### Restore

Run the restore script to import workflows back into the container.

- **Windows**: `.\restore.ps1`
- **Linux/Mac**: `./restore.sh`

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
