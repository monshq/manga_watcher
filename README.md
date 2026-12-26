# Manga Watcher [![Elixir CI](https://github.com/monshq/manga_watcher/actions/workflows/mix_check.yml/badge.svg)](https://github.com/monshq/manga_watcher/actions/workflows/mix_check.yml) [![Coverage Status](https://coveralls.io/repos/github/monshq/manga_watcher/badge.svg?branch=master)](https://coveralls.io/github/monshq/manga_watcher?branch=master)

If you read a lot of ongoing mangas / manhwas, then you probably had difficulties keeping in memory what chapter you stopped at. This project does this for you. You enter manga url, application parses the page and gets manga title, preview and last chapter. Then it scans the page periodically and shows you when there are new chapters you haven't read yet:

![screenshot.png](screenshot.png)

It supports any manga website that doesn't block access to it via captcha or checking for browser features (some of the blocked ones work with the [optional browser](#browser-for-blocked-websites)). To be able to add manga from a new website you have to create it on "Manga websites" page and add css selectors for title, links and preview. If you used ublock to block adds manually before, these selectors are pretty much the same.

# Adding sources with Hermes

Sources can also be added and repaired by the [Hermes](https://github.com/NousResearch/hermes-agent) agent running on the same server. The app exposes an api for it under `/api/agent` (probe a page, test selectors, save a source) and the skill in [hermes/manga-source](hermes/manga-source/SKILL.md) tells the agent how to use it. The app always downloads and parses pages itself, so a source that passes the checks works for the update poller too.

To install the skill, link it into Hermes' skills directory:

```sh
ln -s /path/to/manga_watcher/hermes/manga-source ~/.hermes/skills/manga-source
```

The agent api has no authentication. Block it in the reverse proxy and publish the container port on localhost only (`-p 127.0.0.1:8080:3000`), e.g. for Caddy:

```
@agent_api path /api/agent /api/agent/*
handle @agent_api {
        respond 404
}
```

# Browser for blocked websites

Some websites reject requests of the app but serve the same page to [Blood Browser](https://github.com/context-dot-dev/blood-browser). It runs as a separate service, only websites with the "Download pages with the browser" setting use it. Scripts are not executed, so it doesn't help with captchas and pages rendered by javascript.

Run it in a network shared with the app container, without publishing the port. Don't give it any secrets of the app, the browser is at an early stage and is not audited:

```sh
docker network create manga_watcher_browser
docker run -d --name blood-browser --network manga_watcher_browser --restart unless-stopped \
  --init --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 1g \
  -e BLOOD_BROWSER_TOKEN=<random token> \
  ghcr.io/context-dot-dev/blood-browser:0.1.2@sha256:977f651f5aa88240f74471f08d9cf078cfe7576878874d89acb56c7bd40d44c8 \
  api --workers 1
```

Then connect the app container to the same network and set `BROWSER_URL=http://blood-browser:9222` and `BROWSER_TOKEN=<random token>` for it. The token is required: without one the browser would also open private addresses.

# Deploying

```sh
SERVER=your.server.com make release
```
Requirements:
- psql installed somewhere
- docker or podman to build the image like `docker build .`
- the following env vars set for the container environment: `DB_USERNAME`, `DB_PASSWORD`, `DB_HOSTNAME`, `DB_NAME`, `PHX_HOST`, `SECRET_KEY_BASE`, `S3_BUCKET`, `S3_ASSET_HOST`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`
- optionally `BROWSER_URL` and `BROWSER_TOKEN`, see [above](#browser-for-blocked-websites)

## Maintenance tasks

Update every manga whose preview image is missing:

```sh
bin/manga_watcher rpc 'MangaWatcher.Tasks.UpdateMissingImages.run()'
```

When running from source instead of a release, use `mix mangas.update_missing_images`.
