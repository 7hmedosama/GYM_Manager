# Gym Manager - مدير الصالة الرياضية 🏋️‍♂️

تطبيق إداري متكامل ومصمم خصيصاً لإدارة الصالات الرياضية (Gym Administration) للمالك وطاقم الاستقبال. التطبيق مخصص لإدارة المشتركين، الاشتراكات، المدفوعات، المصروفات التشغيلية، الإشعارات، والتقارير المالية (وليس لمتابعة التمارين الرياضية الشخصية).

---

## 🎨 الهوية البصرية والتصميم (UI/UX)
- **السمة (Theme)**: تصميم ليلي متميز (Premium Dark Theme).
  - الخلفية الرئيسية: `#17191F`
  - الكروت والحاويات: `#282B33`
  - اللون البرتقالي المميز (Accent): `#F39A42`
  - الأخضر للنجاح والنشاط: `#49C98A`
  - الأحمر للتنبيهات والمنتهي: `#E05252`
- **اللغة والاتجاه**: لغة عربية متكاملة كافتراضية مع دعم كامل للاتجاه من اليمين لليسار (RTL) بالإضافة لدعم اللغة الإنجليزية.
- **الخطوط**: خط Cairo العربي الواضح والمريح للعين.
- **العملة**: الجنيه المصري (EGP / ج.م).

---

## 👥 نظام الصلاحيات والمستخدمين (Roles & Permissions)

| الوظيفة / الشاشة | المالك (Owner) | موظف الاستقبال (Receptionist) | ملاحظات الحماية |
|---|:---:|:---:|---|
| **عرض الـ Dashboard** | ✅ | ✅ | موظف الاستقبال لا يرى بطاقات الإيرادات أو المصروفات أو الرسم البياني للأرباح |
| **إضافة عضو جديد** | ✅ | ✅ | متاح للاثنين لتسجيل المشتركين الجدد |
| **تعديل بيانات عضو** | ✅ | ✅ | تعديل الهاتف، الاسم، الملاحظات |
| **إضافة اشتراك وتجديد** | ✅ | ✅ | يدعم المدد المحددة والمخصصة مع حساب تاريخ الانتهاء تلقائياً |
| **تسجيل المدفوعات** | ✅ | ✅ | تسجيل الدفع الكلي أو الجزئي وتحديث الرصيد المتبقي |
| **عرض الأرباح والتقارير** | ✅ | ❌ | **محظور كلياً** على الاستقبال بالواجهة وقواعد الحماية Firestore Rules |
| **إضافة المصروفات التشغيلية**| ✅ | ❌ | تسجيل فواتير الكهرباء، الإيجار، الرواتب، الصيانة |
| **إدارة الموظفين** | ✅ | ❌ | إنشاء حسابات الاستقبال، وتفعيلها أو تعطيلها |

---

## 🏗️ البنية المعمارية للمشروع (Clean Architecture)

```
gym_manager/
│
├── lib/
│   ├── core/
│   │   ├── constants/       # AppColors, AppDimensions, AppStrings
│   │   ├── routing/         # AppRouter, RouteNames
│   │   ├── theme/           # AppTheme (Dark Theme)
│   │   ├── utils/           # DateUtils, CurrencyUtils, Validators, Extensions
│   │   └── widgets/         # CustomButton, CustomTextField, StatCard, Loading, EmptyState, Dialogs
│   │
│   ├── features/
│   │   ├── auth/            # UserModel, AuthProvider, LoginScreen, LoginForm
│   │   ├── dashboard/       # DashboardProvider, DashboardScreen (Role-based metrics)
│   │   ├── members/         # MemberModel, MembersProvider, ListScreen, AddEditScreen, DetailsScreen
│   │   ├── subscriptions/   # SubscriptionModel, SubscriptionsProvider, ListScreen, CreateScreen
│   │   ├── payments/        # PaymentModel, PaymentsProvider, PaymentsListScreen, AddPaymentScreen
│   │   ├── expenses/        # ExpenseModel, ExpensesProvider, ExpensesScreen, AddEditExpenseScreen
│   │   ├── reports/         # ReportsProvider, FinancialReportsScreen (Revenue, Net Cash Flow, Charts)
│   │   ├── notifications/   # NotificationModel, NotificationsProvider, NotificationsScreen
│   │   ├── staff/           # StaffProvider, StaffManagementScreen, StaffCard
│   │   └── settings/        # SettingsScreen (Roles overview, Permissions table, Logout)
│   │
│   ├── services/            # FirebaseService, AuthService, MembersService, SubscriptionsService,
│   │                        # PaymentsService, ExpensesService, NotificationsService, ReportsService, StaffService
│   │
│   └── main.dart            # MultiProvider initialization, Theme, Routing
│
├── firestore.rules          # قواعد الحماية الصارمة وعزل البيانات حسب gymId والدور
├── firestore.indexes.json   # الفهارس المركبة للاستعلامات السريعة
└── functions/               # Firebase Cloud Functions لإشعارات انتهاء الاشتراكات المجدولة
    ├── index.js             # دالة checkSubscriptionExpiryDaily تعمل يومياً بتوقيت Africa/Cairo
    └── package.json
```

---

## 💾 تصميم قاعدة البيانات (Cloud Firestore Design)

جميع السجلات معزولة على مستوى الصالة الرياضية من خلال الحقل الأساسي `gymId`:

1. **`gyms/{gymId}`**:
   - `name`: اسم الصالة الرياضية.
   - `phone`: رقم هاتف الصالة.
   - `ownerId`: معرف المستخدم المالك.
   - `createdAt`: تاريخ إنشاء الصالة.

2. **`users/{userId}`**:
   - `gymId`: الصالة التابع لها.
   - `name`: اسم المستخدم.
   - `email`: البريد الإلكتروني.
   - `role`: الدور (`owner` أو `receptionist`).
   - `isActive`: حالة الحساب (`true` أو `false`).
   - `createdAt`: تاريخ الإنشاء.

3. **`members/{memberId}`**:
   - `gymId`: الصالة التابع لها.
   - `name`: اسم العضو.
   - `phone`: رقم الهاتف (يتم التحقق منه).
   - `gender`: الجنس (`male` أو `female` أو `notSpecified`).
   - `notes`: ملاحظات.
   - `isActive`: نشط أو معطل.
   - `createdAt`, `createdBy`, `updatedAt`, `updatedBy`.

4. **`subscriptions/{subscriptionId}`**:
   - `gymId`: الصالة.
   - `memberId`: معرف العضو.
   - `startDate`: تاريخ البدء.
   - `endDate`: تاريخ الانتهاء (محسوب بدقة).
   - `durationDays`: عدد الأيام (شهر: 30، سنة: 365، أو مخصص).
   - `price`: سعر الاشتراك المطلوب.
   - `paidAmount`: إجمالي المبالغ المدفوعة حتى الآن.
   - `status`: الحالة (`active`, `upcoming`, `expired`, `cancelled`).
   - `createdAt`, `createdBy`.

5. **`payments/{paymentId}`**:
   - `gymId`: الصالة.
   - `memberId`: معرف العضو.
   - `subscriptionId`: معرف الاشتراك التابع له.
   - `amount`: المبلغ المدفوع بالجنيه المصري (سجل غير قابل للتعديل الصامت Immutable).
   - `paymentDate`: تاريخ ووقت الدفع.
   - `method`: طريقة الدفع (`cash`, `card`, `bankTransfer`, `other`).
   - `createdBy`: الموظف الذي قام بالتحصيل.

6. **`expenses/{expenseId}`** *(المالك فقط)*:
   - `gymId`: الصالة.
   - `title`: بيان المصروف.
   - `amount`: قيمة المصروف.
   - `date`: تاريخ الصرف.
   - `category`: التصنيف (إيجار، كهرباء، صيانة، رواتب، إلخ).
   - `createdBy`, `notes`.

7. **`notifications/{notificationId}`**:
   - `notificationId`: معرف حتمي مبني على `"${subscriptionId}_${type}"` لمنع تكرار الإشعارات.
   - `type`: نوع التنبيه (`expiryWarning` قبل يوم، `expired` يوم الانتهاء).
   - `scheduledDate`, `sent`, `isRead`.

---

## ⚙️ خطوات الإعداد والتشغيل (Setup Guide)

### 1. المتطلبات الأساسية
- تثبيت Flutter SDK (الإصدار 3.35.5 أو أحدث مع Dart 3.9.2+).
- تثبيت Node.js (لتشغيل ونشر دوال Firebase Functions).
- حساب Firebase نشط ومشروع جديد في [Firebase Console](https://console.firebase.google.com/).

### 2. تثبيت الحزم (Dependencies)
```bash
flutter pub get
```

### 3. ربط تطبيق Flutter بمشروع Firebase
استخدم أداة FlutterFire CLI الرسمية:
```bash
# تثبيت FlutterFire CLI عالمياً إذا لم يكن مثبتاً
dart pub global activate flutterfire_cli

# ربط التطبيق بالمشروع الخاص بك
flutterfire configure
```
سيقوم الأمر بإنشاء ملف `lib/firebase_options.dart` وإعداد ملفات `google-services.json` لـ Android و `GoogleService-Info.plist` لـ iOS تلقائياً.

### 4. نشر قواعد الحماية والفهارس (Firestore Security Rules & Indexes)
تأكد من تسجيل الدخول بـ Firebase CLI:
```bash
firebase login
firebase deploy --only firestore
```

### 5. نشر دالة الإشعارات المجدولة (Cloud Functions)
```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```
> **ملاحظة**: تتطلب Cloud Functions ترقية خطة Firebase لمشروعك إلى **Blaze Plan** (Pay as you go)، علماً بأن الحصة المجانية الشهرية تغطي تشغيل هذا التطبيق بالكامل مجاناً.

---

## 🧪 تشغيل الاختبارات (Testing)

تم إعداد اختبارات Unit Tests دقيقة لقواعد العمل:
- حسابات تواريخ الاشتراكات والانتهاء بدقة.
- منطق التجديد: إذا كان الاشتراك نشطاً يبدأ من اليوم التالي، وإذا كان منتهياً يبدأ من اليوم.
- صحة حسابات الأرصدة المتبقية والدفع الجزئي.
- حسابات التدفق النقدي وصيغ العملة المصرية.
- التحقق من صحة المدخلات وأرقام الهواتف المصرية (010, 011, 012, 015).

لتشغيل الاختبارات:
```bash
flutter test
```
