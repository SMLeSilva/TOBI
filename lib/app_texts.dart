import 'dart:ui';

enum AppLanguage {
  pt,
  en;

  /// Português abre em PT; qualquer outro idioma abre em EN.
  static AppLanguage fromLocale(Locale locale) =>
      locale.languageCode == 'pt' ? pt : en;
}

/// Textos e formatos da interface em cada idioma.
class AppTexts {
  final String appTitle;
  final String screenTitle;
  final String country;
  final String state;
  final String city;
  final String dateLabel;
  final String checkForecast;
  final String enterLocation;
  final String historicalSummary;
  final String waitingForData;
  final String additionalDetails;
  final String wind;
  final String precipitation;
  final String precipitationUnit;
  final String chanceOfCold;
  final String chanceOfHeat;
  final String dataQuality;
  final String close;
  final String errorLoadingCountries;
  final String errorLoadingStates;
  final String errorLoadingCities;
  final String selectLocation;
  final String invalidDateFormat;
  final String invalidDate;
  final String coordinatesNotFound;
  final String errorFetchingForecast;
  final String aboutTitle;
  final String aboutIntro;
  final String aboutPeriod;
  final String aboutProvidedBy;
  final String gotIt;

  final String decimalSeparator;

  /// true: DD/MM/AAAA. false: YYYY/MM/DD.
  final bool dayFirst;

  const AppTexts._({
    required this.appTitle,
    required this.screenTitle,
    required this.country,
    required this.state,
    required this.city,
    required this.dateLabel,
    required this.checkForecast,
    required this.enterLocation,
    required this.historicalSummary,
    required this.waitingForData,
    required this.additionalDetails,
    required this.wind,
    required this.precipitation,
    required this.precipitationUnit,
    required this.chanceOfCold,
    required this.chanceOfHeat,
    required this.dataQuality,
    required this.close,
    required this.errorLoadingCountries,
    required this.errorLoadingStates,
    required this.errorLoadingCities,
    required this.selectLocation,
    required this.invalidDateFormat,
    required this.invalidDate,
    required this.coordinatesNotFound,
    required this.errorFetchingForecast,
    required this.aboutTitle,
    required this.aboutIntro,
    required this.aboutPeriod,
    required this.aboutProvidedBy,
    required this.gotIt,
    required this.decimalSeparator,
    required this.dayFirst,
  });

  static AppTexts of(AppLanguage language) => switch (language) {
    AppLanguage.pt => _pt,
    AppLanguage.en => _en,
  };

  String formatNumber(double value) =>
      value.toStringAsFixed(1).replaceAll('.', decimalSeparator);

  String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return dayFirst ? '$day/$month/$year' : '$year/$month/$day';
  }

  bool hasDateFormat(String text) => RegExp(
    dayFirst ? r'^\d{2}/\d{2}/\d{4}$' : r'^\d{4}/\d{2}/\d{2}$',
  ).hasMatch(text);

  /// Retorna null se o formato estiver errado ou a data não existir.
  DateTime? parseDate(String text) {
    if (!hasDateFormat(text)) return null;
    final parts = text.split('/').map(int.parse).toList();
    final year = dayFirst ? parts[2] : parts[0];
    final month = parts[1];
    final day = dayFirst ? parts[0] : parts[2];
    final date = DateTime(year, month, day);
    final exists = date.year == year && date.month == month && date.day == day;
    return exists ? date : null;
  }

  static const _pt = AppTexts._(
    appTitle: 'Previsão do Tempo',
    screenTitle: 'Previsão\ndo Tempo',
    country: 'País',
    state: 'Estado',
    city: 'Cidade',
    dateLabel: 'Data (opcional)',
    checkForecast: 'Ver previsão',
    enterLocation: 'Informe um local',
    historicalSummary: 'Resumo histórico',
    waitingForData: 'Aguardando dados...',
    additionalDetails: 'Mais detalhes',
    wind: 'Vento',
    precipitation: 'Precipitação',
    precipitationUnit: 'mm/dia',
    chanceOfCold: 'Chance de frio',
    chanceOfHeat: 'Chance de calor',
    dataQuality: 'Qualidade dos dados',
    close: 'FECHAR',
    errorLoadingCountries: 'Erro ao carregar os países.',
    errorLoadingStates: 'Erro ao carregar os estados.',
    errorLoadingCities: 'Erro ao carregar as cidades.',
    selectLocation: 'Selecione país, estado e cidade.',
    invalidDateFormat: 'Formato de data inválido. Use DD/MM/AAAA.',
    invalidDate: 'Data inválida. Confira o dia, o mês e o ano.',
    coordinatesNotFound: 'Não foi possível encontrar as coordenadas de',
    errorFetchingForecast: 'Erro ao buscar previsão:',
    aboutTitle: 'Sobre os dados',
    aboutIntro: 'As previsões são geradas a partir de dados históricos de ',
    aboutPeriod: '2013 a 2024',
    aboutProvidedBy: ', fornecidos pela ',
    gotIt: 'ENTENDI',
    decimalSeparator: ',',
    dayFirst: true,
  );

  static const _en = AppTexts._(
    appTitle: 'Weather Forecast',
    screenTitle: 'Weather\nForecast',
    country: 'Country',
    state: 'State',
    city: 'City',
    dateLabel: 'Date (Optional)',
    checkForecast: 'Check Forecast',
    enterLocation: 'Enter a location',
    historicalSummary: 'Historical Summary',
    waitingForData: 'Waiting for data...',
    additionalDetails: 'Additional Details',
    wind: 'Wind',
    precipitation: 'Precipitation',
    precipitationUnit: 'mm/day',
    chanceOfCold: 'Chance of Cold',
    chanceOfHeat: 'Chance of Heat',
    dataQuality: 'Data Quality',
    close: 'CLOSE',
    errorLoadingCountries: 'Error loading countries.',
    errorLoadingStates: 'Error loading states.',
    errorLoadingCities: 'Error loading cities.',
    selectLocation: 'Please select a Country, State, and City.',
    invalidDateFormat: 'Invalid date format. Use YYYY/MM/DD.',
    invalidDate: 'Invalid date. Please check the day, month, and year.',
    coordinatesNotFound: 'Could not find coordinates for',
    errorFetchingForecast: 'Error fetching forecast:',
    aboutTitle: 'About the Data',
    aboutIntro: 'Predictions are generated based on historical data from ',
    aboutPeriod: '2013 to 2024',
    aboutProvidedBy: ', provided by ',
    gotIt: 'GOT IT',
    decimalSeparator: '.',
    dayFirst: false,
  );
}
