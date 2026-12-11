part of 'admin_member_detail_page.dart';

extension _AdminMemberDetailPagePets on AdminMemberDetailPage {
  Widget _buildMemberPets() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('members')
          .doc(userId)
          .collection('pets')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('寵物資料讀取失敗：${snapshot.error}');
        }

        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final pets = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {'petId': doc.id, ...data};
        }).toList();

        if (pets.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text('尚無寵物資料'),
          );
        }

        return Column(
          children: pets.map((pet) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AdminBookingPetCard(
                pet: Map<String, dynamic>.from(pet),
                shopId: shopId,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
