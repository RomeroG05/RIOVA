import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/river_reading.dart';
import 'codecs/content_codec.dart';
import 'firebase_bootstrap.dart';

/// Documentos `sensors/{id}` en tiempo real. Un sensor IoT real escribe ahí
/// (con una cuenta de servicio) `live: {...}` y `liveAt`.
class SensorRemote {
  SensorRemote(this._db);

  final FirebaseFirestore _db;

  Stream<Map<String, SensorDoc>> watch() => _db
      .collection(ContentCol.sensors)
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            d.id: ContentCodec.sensorFromMap(d.id, plainData(d.data())),
        },
      );
}
