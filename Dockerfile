FROM ruby:3.3.4

ENV DATABASE_URL=
ENV REDIS_URL=
ENV BUNDLE_JOBS=4 \
    BUNDLE_RETRY=3

LABEL maintainer="gilcierweb@gmail.com"

# Node 22 + yarn (sem apt-get upgrade: era o passo que gastava ~4 min a toa)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - && \
    apt-get install -y --no-install-recommends nodejs && \
    rm -rf /var/lib/apt/lists/* && \
    npm install --global yarn@1.22

WORKDIR /app

# Gems: instaladas em paralelo; nokogiri usa a versao pre-compilada (bem mais rapido)
COPY Gemfile Gemfile.lock ./
RUN bundle install

COPY package.json yarn.lock ./
RUN yarn config set ignore-engines true && yarn install --check-files --network-timeout 600000

COPY . ./

RUN mkdir -p tmp/pids log && yarn run build

# Executa a criacao/atualizacao do Banco de Dados
ENV DEPLOY_DATABASE=false

# Executa os testes
ENV PERFORM_TESTS=false

# Inicia a aplicacao
ENV START_APP=true

# Valor atribuido a RAILS_ENV (padrao: development)
ENV CONFIG=development

ENTRYPOINT ["./entrypoints/app-entrypoint.sh"]
