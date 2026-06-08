import 'dart:convert';
import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../services/local_storage_service.dart';
import '../models/setting_user_model.dart';
import '../../domain/entities/setting_user_entity.dart';
import '../../domain/repositories/setting_repository.dart';
import '../datasources/setting_remote_data_source.dart';

class SettingRepositoryImpl implements SettingRepository {
  final SettingRemoteDataSource remoteDataSource;
  final LocalStorageService localStorageService;

  const SettingRepositoryImpl({
    required this.remoteDataSource,
    required this.localStorageService,
  });

  @override
  Future<Either<Failure, SettingUserEntity>> getUserProfile() async {
    try {
      final model = await remoteDataSource.getUserProfile();
      
      // Save to local storage
      final jsonString = jsonEncode(model.toJson());
      await localStorageService.setString('cached_user_profile', jsonString);
      
      return Right(model);
    } catch (e) {
      // If internet fails, fallback to local storage
      try {
        final cachedJson = localStorageService.getString('cached_user_profile');
        if (cachedJson != null && cachedJson.isNotEmpty) {
          final Map<String, dynamic> decoded = jsonDecode(cachedJson);
          final cachedModel = SettingUserModel.fromJson(decoded);
          return Right(cachedModel);
        }
      } catch (_) {}
      
      if (e is ServerException) {
        return Left(ServerFailure(e.message));
      }
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Either<Failure, SettingUserEntity>? getCachedUserProfile() {
    try {
      final cachedJson = localStorageService.getString('cached_user_profile');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        final cachedModel = SettingUserModel.fromJson(decoded);
        return Right(cachedModel);
      }
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
    return null;
  }

  @override
  Future<Either<Failure, SettingUserEntity>> updateUserProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
  }) async {
    try {
      final current = await getUserProfile();
      String currentId = '';
      current.fold(
        (failure) => throw Exception('Gagal mendapatkan ID user saat ini untuk pembaruan profil.'),
        (user) => currentId = user.id,
      );

      final updated = await remoteDataSource.updateUserProfile(
        userId: currentId,
        fullName: fullName,
        phoneNumber: phoneNumber,
        address: address,
      );

      // Save updated to local storage
      final jsonString = jsonEncode(updated.toJson());
      await localStorageService.setString('cached_user_profile', jsonString);

      return Right(updated);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
