FROM registry.heroiclabs.com/heroiclabs/nakama:3.42.0
COPY modules /nakama/data/modules
COPY deploy/nakama.yml /nakama/data/deploy.yml
