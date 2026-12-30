# Automatio for Redmine

Research a question from an issue. The [Automatio](https://automatio.ai) agent searches the web, opens public pages and answers with the sources, right below the description of the issue.

- **Research**: an answer to your question, with a link to the page behind each fact.
- **Check facts**: which statements in a pasted text do public sources confirm or contradict?
- **Put it in a comment**: the answer goes into the comment field, where you edit it before you submit it. The plugin itself never writes in your issues.

![An answer in an issue](https://raw.githubusercontent.com/automatio-co/redmine_automatio/main/docs/answer.png)

## Install

```bash
cd /path/to/redmine/plugins
git clone https://github.com/automatio-co/redmine_automatio.git
```

Restart Redmine. There is no database migration and no extra gem. Works with Redmine 6.0, 6.1 and 7.0.

## Set up

1. Make an API key at [automatio.ai/integrations](https://automatio.ai/integrations?tab=api-keys). Switch on agent runs for it, limit it to the web tools and give it a credit limit. New accounts start with 1,000 free credits, without a card.
2. Save it under Administration, Plugins, Automatio, Configure. Then press "Check the saved key". You can also set `AUTOMATIO_API_KEY` in the environment of the server.
3. Switch on the module Automatio in a project, and give a role the permission "Use Automatio in issues".

The key is never shown again. It is encrypted in the database if you have set `database_cipher_key` in `config/configuration.yml`, like Redmine's other passwords.

## Good to know

- Each question spends credits of the key's owner. Prices are in the [API documentation](https://automatio.ai/api-docs).
- A question takes from ten seconds to some minutes. The browser asks for the answer every few seconds, so Redmine itself never waits. You can leave the page and come back in the same tab.
- What a person types in the panel is sent to automatio.ai. The subject and the description of the issue are sent only if they tick the box. Nothing else is sent. See the [privacy policy](https://automatio.ai/privacy).
- A person can read only the answers to their own questions.
- An AI writes the answers. Check the sources before you rely on them.
- Projects with Textile get the comment in Textile.

## Uninstall

Remove the folder `plugins/redmine_automatio` and restart Redmine.

## Development

```bash
bundle exec rake redmine:plugins:test NAME=redmine_automatio
```

MIT licence. Questions: support@automatio.ai
