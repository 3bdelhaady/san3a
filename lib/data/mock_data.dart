import 'models.dart';

/// Seed data. Names, areas and specialties are placeholders: the specialty
/// and area lists are edited by the admin and will be real data in Firebase.
class MockData {
  MockData({
    required this.specialties,
    required this.areas,
    required this.craftsmen,
    required this.requests,
    required this.offers,
    required this.messages,
    required this.complaints,
    required this.ledger,
    required this.ratings,
  });

  final List<Specialty> specialties;
  final List<Area> areas;
  final List<Craftsman> craftsmen;
  final List<ServiceRequest> requests;
  final List<Offer> offers;
  final List<ChatMessage> messages;
  final List<Complaint> complaints;
  final List<LedgerEntry> ledger;
  final List<Rating> ratings;

  static MockData build(DateTime now) {
    DateTime ago({int minutes = 0, int hours = 0, int days = 0}) => now
        .subtract(Duration(minutes: minutes, hours: hours, days: days));

    final specialties = <Specialty>[
      const Specialty('s1', 'سباكة'),
      const Specialty('s2', 'كهرباء'),
      const Specialty('s3', 'نجارة'),
      const Specialty('s4', 'نقاشة'),
      const Specialty('s5', 'تكييف وتبريد'),
      const Specialty('s6', 'حدادة وألوميتال'),
      const Specialty('s7', 'سيراميك وبلاط'),
      const Specialty('s8', 'صيانة أجهزة منزلية'),
    ];

    final areas = <Area>[
      const Area('a1', 'وسط البلد'),
      const Area('a2', 'ميدان بنزيون'),
      const Area('a3', 'حي الجامعة'),
      const Area('a4', 'الحجيرات'),
      const Area('a5', 'فاو قبلي'),
      const Area('a6', 'نجع حمادي'),
    ];

    final craftsmen = <Craftsman>[
      Craftsman(
        id: 'c1',
        name: 'أحمد علي',
        phone: '01000000001',
        specialtyIds: ['s1', 's2'],
        areaIds: ['a1', 'a2', 'a3'],
        status: CraftsmanStatus.approved,
        jobsDone: 12,
      ),
      Craftsman(
        id: 'c2',
        name: 'محمد حسن',
        phone: '01000000002',
        specialtyIds: ['s1', 's8'],
        areaIds: ['a1', 'a3'],
        status: CraftsmanStatus.approved,
        jobsDone: 31,
      ),
      Craftsman(
        id: 'c3',
        name: 'مصطفى سيد',
        phone: '01000000003',
        specialtyIds: ['s2', 's5'],
        areaIds: ['a2', 'a3', 'a4'],
        status: CraftsmanStatus.approved,
        jobsDone: 8,
      ),
      Craftsman(
        id: 'c4',
        name: 'كريم عادل',
        phone: '01000000004',
        specialtyIds: ['s3'],
        areaIds: ['a1'],
        status: CraftsmanStatus.pending,
      ),
      Craftsman(
        id: 'c5',
        name: 'إبراهيم فتحي',
        phone: '01000000005',
        specialtyIds: ['s4', 's7'],
        areaIds: ['a3', 'a5'],
        status: CraftsmanStatus.rejected,
        rejectionReason: 'صورة البطاقة غير واضحة، ارفع صورة أوضح.',
      ),
    ];

    final requests = <ServiceRequest>[
      // Requests of the signed-in mock user (u1).
      ServiceRequest(
        id: 'r1',
        userId: 'u1',
        userName: 'طالب جامعة قنا',
        specialtyId: 's1',
        areaId: 'a3',
        description: 'تسريب مياه تحت حوض المطبخ، محتاج حد يعاين ويصلحه في أقرب وقت.',
        photoCount: 2,
        createdAt: ago(hours: 3),
      ),
      ServiceRequest(
        id: 'r2',
        userId: 'u1',
        userName: 'طالب جامعة قنا',
        specialtyId: 's2',
        areaId: 'a3',
        description: 'تركيب نجفة في الصالة وتغيير مفتاحين إنارة.',
        photoCount: 1,
        createdAt: ago(days: 1),
        status: RequestStatus.inProgress,
        acceptedOfferId: 'o3',
      ),
      ServiceRequest(
        id: 'r3',
        userId: 'u1',
        userName: 'طالب جامعة قنا',
        specialtyId: 's5',
        areaId: 'a2',
        description: 'صيانة تكييف لا يبرد.',
        photoCount: 0,
        createdAt: ago(days: 6),
        status: RequestStatus.done,
        acceptedOfferId: 'o5',
        paymentMethod: PaymentMethod.cash,
      ),
      // Open for 9 days with nobody picked: expires when the store loads.
      ServiceRequest(
        id: 'r8',
        userId: 'u1',
        userName: 'طالب جامعة قنا',
        specialtyId: 's3',
        areaId: 'a1',
        description: 'تركيب رف خشب في الغرفة.',
        photoCount: 0,
        createdAt: ago(days: 9),
      ),
      // Requests of other users, seen by craftsmen.
      ServiceRequest(
        id: 'r4',
        userId: 'u2',
        userName: 'عميل آخر',
        specialtyId: 's1',
        areaId: 'a1',
        description: 'تغيير خلاط الحمام وفحص ضغط المياه.',
        photoCount: 3,
        createdAt: ago(minutes: 40),
      ),
      ServiceRequest(
        id: 'r5',
        userId: 'u3',
        userName: 'عميل آخر',
        specialtyId: 's2',
        areaId: 'a2',
        description: 'الكهرباء بتفصل كل شوية في الشقة، محتاج فحص اللوحة.',
        photoCount: 1,
        createdAt: ago(hours: 5),
      ),
      ServiceRequest(
        id: 'r6',
        userId: 'u4',
        userName: 'عميل آخر',
        specialtyId: 's3',
        areaId: 'a1',
        description: 'تصليح باب دولاب وتغيير المفصلات.',
        photoCount: 0,
        createdAt: ago(hours: 8),
      ),
      ServiceRequest(
        id: 'r7',
        userId: 'u5',
        userName: 'عميل آخر',
        specialtyId: 's1',
        areaId: 'a5',
        description: 'سباكة حمام جديد.',
        photoCount: 2,
        createdAt: ago(days: 1, hours: 2),
      ),
    ];

    final offers = <Offer>[
      Offer(
        id: 'o1',
        requestId: 'r1',
        craftsmanId: 'c2',
        price: 150,
        note: 'أقدر أجيلك النهاردة بعد العصر، السعر شامل قطع الغيار البسيطة.',
        createdAt: ago(hours: 2, minutes: 30),
      ),
      Offer(
        id: 'o2',
        requestId: 'r1',
        craftsmanId: 'c1',
        price: 120,
        note: 'المعاينة مجانية والسعر نهائي بعد الكشف.',
        createdAt: ago(hours: 1),
      ),
      Offer(
        id: 'o3',
        requestId: 'r2',
        craftsmanId: 'c1',
        price: 200,
        note: 'تركيب وتوصيل كامل.',
        createdAt: ago(days: 1, hours: -1),
        status: OfferStatus.accepted,
      ),
      Offer(
        id: 'o4',
        requestId: 'r2',
        craftsmanId: 'c3',
        price: 260,
        note: 'السعر يشمل الخامات.',
        createdAt: ago(days: 1, hours: -2),
        status: OfferStatus.rejected,
      ),
      Offer(
        id: 'o5',
        requestId: 'r3',
        craftsmanId: 'c3',
        price: 180,
        note: 'تنظيف وفحص غاز.',
        createdAt: ago(days: 6),
        status: OfferStatus.accepted,
      ),
    ];

    final messages = <ChatMessage>[
      ChatMessage(
        offerId: 'o2',
        fromRole: Role.user,
        text: 'السلام عليكم، تقدر تيجي الساعة كام؟',
        sentAt: ago(minutes: 50),
      ),
      ChatMessage(
        offerId: 'o2',
        fromRole: Role.craftsman,
        text: 'وعليكم السلام، أقدر أكون عندك بعد المغرب.',
        sentAt: ago(minutes: 42),
      ),
      ChatMessage(
        offerId: 'o3',
        fromRole: Role.craftsman,
        text: 'تمام، هعدي عليك بكرة الصبح إن شاء الله.',
        sentAt: ago(hours: 20),
      ),
    ];

    final complaints = <Complaint>[
      Complaint(
        id: 'k1',
        requestId: 'r3',
        fromName: 'عميل آخر',
        aboutName: 'مصطفى سيد',
        text: 'الصنايعي اتأخر عن الميعاد ساعتين من غير ما يبلغ.',
        createdAt: ago(days: 2),
      ),
      Complaint(
        id: 'k2',
        requestId: 'r2',
        fromName: 'عميل آخر',
        aboutName: 'محمد حسن',
        text: 'السعر النهائي اتغير عن العرض.',
        createdAt: ago(days: 4),
        status: ComplaintStatus.resolved,
      ),
    ];

    Rating r(String id, String to, int stars, String comment, int days) =>
        Rating(
          id: id,
          requestId: 'old-$id',
          fromRole: Role.user,
          toId: to,
          stars: stars,
          comment: comment,
          createdAt: ago(days: days),
        );

    final ratings = <Rating>[
      r('g1', 'c1', 5, 'شغل نضيف وملتزم بالميعاد.', 20),
      r('g2', 'c1', 4, '', 14),
      r('g3', 'c2', 5, 'ممتاز.', 30),
      r('g4', 'c2', 5, '', 25),
      r('g5', 'c2', 4, 'اتأخر شوية بس الشغل كويس.', 12),
      r('g6', 'c3', 4, '', 9),
    ];

    return MockData(
      ratings: ratings,
      specialties: specialties,
      areas: areas,
      craftsmen: craftsmen,
      requests: requests,
      offers: offers,
      messages: messages,
      complaints: complaints,
      ledger: <LedgerEntry>[],
    );
  }
}
