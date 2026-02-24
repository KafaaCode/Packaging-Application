import 'package:flutter/material.dart';
import 'package:frip_trading/core/localization/generated/l10n.dart';

class SettingsDialogs {
  static void aboutUs(BuildContext context) {
    Lang lang = Lang.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.aboutUs),
        content: SingleChildScrollView(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            width: double.infinity,
            child: const Text(
              'نحن Frip Trading، شركة رائدة ومتخصصة في مجالات التجارة والتغليف.\n\n'
              'تتمثل مهمتنا الأساسية في قيادة أنشطة التجارة الإلكترونية بالجملة، حيث نعمل على تسهيل العمليات التجارية '
              'وتوفير مجموعة واسعة من المنتجات عالية الجودة لشركائنا وعملائنا من الشركات.\n\n'
              'نلتزم بتطبيق أحدث ممارسات التغليف لضمان وصول البضائع بحالة ممتازة، '
              'ونبني شراكاتنا على الكفاءة، الجودة، والموثوقية العالية في جميع مراحل سلسلة التوريد.',
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(lang.close),
          ),
        ],
      ),
    );
  }

  static void privacyPolicy(BuildContext context) {
    const String privacyPolicyContent = '''
This Privacy Policy governs the manner in which our application collects, uses, maintains, and discloses information collected from users (each, a "User") of the app.

Frip Trading is an application for selling packaging bags. We respect your privacy and protect your personal data in accordance with Belgian law, GDPR, and Apple App Store requirements.

1. Data We Collect

We may collect the following data:

• Name
• Phone number
• Email address (if provided)
• Delivery address
• Order information

This data is only collected when you provide it.

2. How We Use Data

We use your data only to:

• Process and deliver orders
• Contact you regarding your order
• Provide support
• Improve the app

We do not use your data for advertising without your consent.

3. Data Sharing

We do not sell or rent your personal data.

We only share data with:

• Delivery services
• When required by law

4. Data Protection

We take appropriate measures to protect your data.

5. Your Rights

Under GDPR, you have the right to:

• Access your data
• Correct your data
• Request deletion

Contact us to exercise these rights.

6. Contact

Email: abdulkarim@friptrading.com
''';
    Lang lang = Lang.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.privacyPolicy),
        content: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          width: double.infinity,
          child: const SingleChildScrollView(
            child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(privacyPolicyContent)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(lang.close),
          ),
        ],
      ),
    );
  }

  static void termsAndConditions(BuildContext context) {
    const String _termsContent = '''
Terms and Conditions – Frip Trading

Please read these Terms and Conditions carefully before using the Frip Trading app. By using the app, you agree to these terms.

---

1. App Description

Frip Trading is an application that allows users to browse and purchase packaging bags and request delivery.

---

2. App Usage

You agree to:

• Provide accurate information
• Use the app legally
• Not misuse or attempt to hack the app
• Not use the app for illegal activities

We reserve the right to suspend accounts that violate these terms.

---

3. Orders and Payment

• By placing an order, you agree to purchase at the displayed price
• You must provide correct delivery information
• We may cancel orders in certain cases (such as product unavailability)

---

4. Delivery

• Orders will be delivered to the provided address
• Frip Trading is not responsible for delays caused by incorrect address
• Delivery time may vary depending on location

---

5. Pricing

• Prices are displayed داخل التطبيق
• We reserve the right to change prices at any time
• Confirmed orders will not be affected

---

6. Liability

We aim to provide reliable service but do not guarantee uninterrupted or error-free operation.

---

7. Privacy

Your use of the app is also governed by our Privacy Policy.

---

8. Changes

We may update these terms at any time. Continued use means acceptance of changes.

---

9. Contact

Email: abdulkarim@friptrading.com
''';
    Lang lang = Lang.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.termsAndConditions),
        content: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          width: double.infinity,
          child: SingleChildScrollView(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: const Text(_termsContent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(lang.close),
          ),
        ],
      ),
    );
  }
}
