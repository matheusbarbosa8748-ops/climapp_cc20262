import 'package:climapp_cc20262/src/models/city_local_entity.dart';
import 'package:climapp_cc20262/src/models/forecast_model.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class CityLocalRepository {
  final AppDatabase _dbProvider;

  CityLocalRepository({AppDatabase? dbProvider})
    : _dbProvider = dbProvider ?? AppDatabase.instance;

  // Inserção ou atualização em caso de conflito (Upsert)
  Future<void> saveCity(CityLocalEntity city) async {
    final db = await _dbProvider.database;
    await db.insert(
      'cached_cities',
      city.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Batch insert para persistir listas com alto desempenho
  Future<void> saveAllCities(List<CityLocalEntity> cities) async {
    final db = await _dbProvider.database;
    final batch = db.batch();
    for (final city in cities) {
      batch.insert(
        'cached_cities',
        city.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // Salva a lista de previsões dos próximos dias para uma cidade na tabela cached_forecasts
  Future<void> saveForecastsForCity(
    String cityName,
    List<ForecastModel> forecasts,
  ) async {
    final db = await _dbProvider.database;
    final batch = db.batch();

    batch.delete(
      'cached_forecasts',
      where: 'LOWER(city_name) = ?',
      whereArgs: [cityName.toLowerCase().trim()],
    );

    for (final forecast in forecasts) {
      batch.insert('cached_forecasts', {
        'city_name': cityName.trim(),
        'date': forecast.date,
        'weekday': forecast.weekday,
        'max': forecast.max,
        'min': forecast.min,
        'humidity': forecast.humidity,
        'cloudiness': forecast.cloudiness,
        'rain': forecast.rain,
        'rain_probability': forecast.rainProbability,
        'wind_speedy': forecast.windSpeedy,
        'sunrise': forecast.sunrise,
        'sunset': forecast.sunset,
        'moon_phase': forecast.moonPhase,
        'description': forecast.description,
        'condition': forecast.condition,
      });
    }

    await batch.commit(noResult: true);
  }

  // Busca as previsões salvas dos próximos dias de uma cidade específica
  Future<List<ForecastModel>> getForecastsForCity(String cityName) async {
    final db = await _dbProvider.database;
    final result = await db.query(
      'cached_forecasts',
      where: 'LOWER(city_name) = ?',
      whereArgs: [cityName.toLowerCase().trim()],
      orderBy: 'id ASC',
    );

    return result
        .map(
          (map) => ForecastModel(
            date: map['date'] as String? ?? '',
            weekday: map['weekday'] as String? ?? '',
            max: (map['max'] as num?)?.toInt() ?? 0,
            min: (map['min'] as num?)?.toInt() ?? 0,
            humidity: (map['humidity'] as num?)?.toInt() ?? 0,
            cloudiness: (map['cloudiness'] as num?)?.toDouble() ?? 0.0,
            rain: (map['rain'] as num?)?.toDouble() ?? 0.0,
            rainProbability: (map['rain_probability'] as num?)?.toInt() ?? 0,
            windSpeedy: map['wind_speedy'] as String? ?? '',
            sunrise: map['sunrise'] as String? ?? '',
            sunset: map['sunset'] as String? ?? '',
            moonPhase: map['moon_phase'] as String? ?? '',
            description: map['description'] as String? ?? '',
            condition: map['condition'] as String? ?? '',
          ),
        )
        .toList();
  }

  // Busca todas as cidades salvas para renderização offline
  Future<List<CityLocalEntity>> getAllCities() async {
    final db = await _dbProvider.database;
    final result = await db.query('cached_cities', orderBy: 'name ASC');
    return result.map((map) => CityLocalEntity.fromMap(map)).toList();
  }

  // Deleta registros inválidos ou fallbacks indesejados (como 'São Paulo' ou 'não definida')
  Future<int> deleteInvalidCities() async {
    final db = await _dbProvider.database;
    await db.delete(
      'cached_forecasts',
      where: "LOWER(city_name) = ? OR LOWER(city_name) LIKE ?",
      whereArgs: ['são paulo', '%não definida%'],
    );
    return await db.delete(
      'cached_cities',
      where: "LOWER(name) = ? OR LOWER(name) LIKE ? OR LOWER(state) LIKE ?",
      whereArgs: ['são paulo', '%não definida%', '%não definida%'],
    );
  }

  // Limpeza de cache antigo se necessário
  Future<int> clearCache() async {
    final db = await _dbProvider.database;
    await db.delete('cached_forecasts');
    return await db.delete('cached_cities');
  }
}
