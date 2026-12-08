import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api.g.dart';

@RestApi(
  baseUrl:
  'https://script.google.com/macros/s/AKfycbz_iXfjiRHThy3SUCMXcMF5_sEqygfIpbZ9D_qPzgYna9ahAefwTxmTywHddyfJBl9-oQ/exec',
)
abstract class AuthApi {
  factory AuthApi(Dio dio, {String? baseUrl}) = _AuthApi;

  @POST('')
  Future<HttpResponse<dynamic>> request(
      @Body() Map<String, dynamic> body,
      );

  @POST('')
  Future<dynamic> getProfile(
      @Body() Map<String, dynamic> body,
      );

  @POST('')
  Future<dynamic> updateProfile(
      @Body() Map<String, dynamic> body,
      );

  @POST('')
  Future<dynamic> changePassword(
      @Body() Map<String, dynamic> body,
      );
}