import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';

/// One canned reply.
class Reply {
  const Reply(this.status, [this.body]);

  final int status;

  /// Encoded as JSON. Null sends an empty body (for example a 204).
  final Object? body;
}

/// A Dio adapter that records every request and answers from [replies] in
/// order (the last reply repeats). [offline] fails every call as a lost
/// connection instead.
class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter(this.replies, {this.offline = false});

  final List<Reply> replies;
  final bool offline;
  final requests = <RequestOptions>[];

  RequestOptions get last => requests.last;

  /// The JSON body of request [index] exactly as sent.
  Object? bodyOf(int index) {
    final data = requests[index].data;
    return data is String ? jsonDecode(data) : data;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final reply = replies[(requests.length - 1).clamp(0, replies.length - 1)];
    return ResponseBody.fromString(
      reply.body == null ? '' : jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// An [ApiClient] that talks only to [adapter].
ApiClient apiClientFor(RecordingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  return ApiClient(client: dio);
}
