import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/movie.dart';

class MovieRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Live list of movies. Change a field in the Console and the UI updates.
  Stream<List<Movie>> watchMovies() {
    return _db.collection('movies').snapshots().map((snap) =>
        snap.docs.map((d) => Movie.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => a.id.compareTo(b.id)));
  }
}
