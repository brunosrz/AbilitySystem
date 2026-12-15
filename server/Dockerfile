FROM docker.io/heroiclabs/nakama:3.42.0

COPY build/index.js /nakama/data/modules/index.js
COPY deploy/deploy-instance.sh /opt/ability-system-nakama/deploy-assets/deploy-instance.sh
COPY deploy/docker-compose.aws.yml /opt/ability-system-nakama/deploy-assets/docker-compose.aws.yml
COPY deploy/Caddyfile /opt/ability-system-nakama/deploy-assets/Caddyfile
