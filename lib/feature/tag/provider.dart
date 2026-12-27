import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:otraku/util/graphql.dart';
import 'package:otraku/feature/tag/model.dart';
import 'package:otraku/feature/repository/provider.dart';

final tagsProvider = FutureProvider(
  (ref) async => TagCollection(await ref.read(repositoryProvider).request(GqlQuery.genresAndTags)),
);
