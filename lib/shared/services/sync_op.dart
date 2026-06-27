/// A single offline write operation waiting to be flushed to Firestore.
class SyncOp {
  const SyncOp({
    required this.id,
    required this.collection,
    required this.docId,
    required this.data,
    required this.type,
  });

  /// Merge (set with merge) or delete.
  final String id;
  final String collection;
  final String docId;
  final Map<String, dynamic> data;
  final String type; // 'set' | 'delete'

  Map<String, dynamic> toMap() => {
        'id': id,
        'collection': collection,
        'docId': docId,
        'data': data,
        'type': type,
      };

  factory SyncOp.fromMap(Map map) => SyncOp(
        id: map['id'] as String,
        collection: map['collection'] as String,
        docId: map['docId'] as String,
        data: Map<String, dynamic>.from(map['data'] as Map? ?? {}),
        type: map['type'] as String,
      );
}
