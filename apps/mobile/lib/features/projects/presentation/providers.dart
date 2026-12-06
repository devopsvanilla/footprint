import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/property_repository_impl.dart';
import '../domain/entities.dart';
import '../domain/property_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final propertiesProvider = StreamProvider.autoDispose<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).watchProperties(),
);

final propertyProvider = StreamProvider.autoDispose.family<Property?, int>(
  (ref, id) => ref.watch(propertyRepositoryProvider).watchProperty(id),
);

final roomsProvider = StreamProvider.autoDispose.family<List<Room>, int>(
  (ref, propertyId) =>
      ref.watch(propertyRepositoryProvider).watchRooms(propertyId),
);

final roomProvider = StreamProvider.autoDispose.family<Room?, int>(
  (ref, id) => ref.watch(propertyRepositoryProvider).watchRoom(id),
);
