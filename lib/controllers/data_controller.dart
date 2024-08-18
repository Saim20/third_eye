import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:third_eye/controllers/auth_controller.dart';
import 'package:third_eye/models/daily_account.dart';
import 'package:third_eye/models/member.dart';
import 'package:third_eye/models/name_link.dart';
import 'package:third_eye/models/up_user.dart';

final dataController = DataController();

class DataController with ChangeNotifier {
  final FirebaseFirestore _store = FirebaseFirestore.instance;

  List<AccountRecord> accounts = [];

  AuthController? _authController;

  Map<String, Member> members = {};

  List<String> departments = [];

  List<NameLink>? sheets;
  List<NameLink>? dataTables;

  setAuthController(AuthController authController) {
    _authController = authController;
  }

  companyPostLogin() {
    final companyDataPath =
        _store.collection(_authController!.user!.company!).doc('data');
    getSheets(companyDataPath);
    getTables(companyDataPath);
    initialize();
  }

  void userPostLogin() {}

  Future<String> createUser({
    required String email,
    required String fullName,
    required String? phoneNumber,
    required String uid,
    String? profilePictureUrl,
  }) async {
    // * Create user if not exists
    try {
      final data = {
        'email': email,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'profile_picture_url': profilePictureUrl,
      };
      await _store.collection('users').doc(uid).get().then((value) {
        if (!value.exists) {
          _store.collection('users').doc(uid).set(data);
        }
      });
      return 'success';
    } catch (e) {
      log(e.toString());
      return 'Failed to create user';
    }
  }

  listenToUser(
      {required String id, required Function(UpUser user) listener}) async {
    try {
      _store.collection('users').doc(id).snapshots().listen((event) {
        if (event.exists) {
          Map<String, dynamic> user = event.data()!;
          listener(UpUser.fromMap(user, id));
        }
      });
      return null;
    } catch (e) {
      log(e.toString());
      return null;
    }
  }

  Future<String> updateUser({
    required String email,
    required String fullName,
    required String? phoneNumber,
    required String id,
    String? profilePictureUrl,
  }) async {
    try {
      final data = {
        'email': email,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'profile_picture_url': profilePictureUrl,
      };
      await _store.collection('users').doc(email).update(data);
      return 'success';
    } catch (e) {
      return 'Failed to update user';
    }
  }

  getSheets(DocumentReference<Map<String, dynamic>> companyDataPath) async {
    if (sheets == null) {
      sheets = [];
      try {
        companyDataPath.collection('sheets').get().then((value) {
          if (value.docs.isNotEmpty) {
            for (var doc in value.docs) {
              sheets!.add(NameLink(
                name: doc.data()['name'],
                url: doc.data()['url'],
              ));
            }
          }
        });
      } catch (e) {
        log(e.toString());
        rethrow;
      }
    }
  }

  getTables(DocumentReference<Map<String, dynamic>> companyDataPath) async {
    if (dataTables == null) {
      dataTables = [];
      try {
        companyDataPath.collection('tables').get().then((value) {
          if (value.docs.isNotEmpty) {
            for (var doc in value.docs) {
              dataTables!.add(NameLink(
                name: doc.data()['name'],
                url: doc.data()['url'],
              ));
            }
          }
        });
      } catch (e) {
        log(e.toString());
        rethrow;
      }
    }
  }

  Future<String> getReportUrl(String name, String month) async {
    try {
      final doc = await _store
          .collection(authController.user!.company!)
          .doc('data')
          .collection('reports')
          .doc('$name-$month')
          .get();
      if (doc.exists) {
        return doc.data()!['url'];
      }
      return '';
    } catch (e) {
      log(e.toString());
      return '';
    }
  }

  Future<String> initialize() async {
    try {
      _store
          .collection('users')
          .where('company', isEqualTo: _authController!.user!.company!)
          .snapshots()
          .listen((event) {
        if (event.docs.isNotEmpty) {
          for (var doc in event.docs) {
            members[doc.id] = Member.fromMap(doc.data(), doc.id);
          }
          notifyListeners();

          // ? Fetch company data
          _store
              .collection(_authController!.user!.company!)
              .doc('data')
              .get()
              .then((value) {
            if (value.exists) {
              final data = value.data()!;
              departments = List.from(data['departments']);
            }
          });
        }
      });
      return 'success';
    } catch (e) {
      log(e.toString());
      return 'Failed to retrieve members';
    }
  }

  Member? getMember(String id) {
    return members[id];
  }
}
