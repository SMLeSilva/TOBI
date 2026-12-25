# TOBI — Temperature, Observation & Behavior Index

**Demo:** https://smlesilva.github.io/TOBI-app/
**APK:** https://github.com/Pedr0bert/TOBI/releases/download/app/TOBI.1.apk

Projeto do **Team BOREALIS** para o **NASA Space Apps Challenge 2025**, no desafio
**"Will It Rain on My Parade?"**: estimar, para uma cidade e uma data futuras, a
probabilidade de condições climáticas extremas (muito quente, muito frio, muito
vento, muita chuva) a partir do histórico da NASA.

## Como funciona

Você escolhe país, estado, cidade e uma data. O backend busca na **NASA POWER API**
os registros daquele mesmo dia/mês entre **2013 e 2024** (temperatura a 2m `T2M`,
vento a 2m `WS2M` e precipitação `PRECTOTCORR`), calcula médias, desvios-padrão e
limiares de extremo (ex.: muito quente = acima da média + 1,5× desvio-padrão) e
devolve as probabilidades com uma mensagem em linguagem natural e um indicador de
confiabilidade dos dados.

Exemplo: para 14/05/2026, o TOBI analisa todos os dias 14/05 de 2013 a 2024
naquela localização.

## Papéis no time

- **Samuel Rodrigues** ([@SMLeSilva](https://github.com/SMLeSilva)) — 100% do
  frontend multiplataforma (web e mobile) em **Flutter/Dart**: seleção geográfica
  hierárquica (país → estado → cidade), integração com as APIs e exibição dos
  resultados.
- **Pedro** ([@Pedr0bert](https://github.com/Pedr0bert)) — backend em
  **Python/Flask**: endpoint `/weather_probability`, consumo da NASA POWER API e
  os cálculos estatísticos. Repositório original do time:
  [Pedr0bert/TOBI](https://github.com/Pedr0bert/TOBI).

## Stack

- **Frontend:** Flutter / Dart (web + Android), pacote `http`
- **Backend:** Python, Flask, API REST em JSON (hospedado no Render)
- **Dados:** NASA POWER API (`/temporal/daily/point`), CountriesNow e
  Open-Meteo (geocodificação)

## Como rodar o frontend

```bash
flutter pub get
flutter run            # mobile/desktop
flutter run -d chrome  # web
```

O app consome o backend publicado; a primeira consulta pode demorar alguns
segundos enquanto o serviço gratuito do Render "acorda".
