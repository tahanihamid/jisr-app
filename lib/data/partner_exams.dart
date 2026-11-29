import 'package:flutter/material.dart';

// One office / company that offers an exam (all names are fictional)
class PartnerOffice {
  final String name;
  final String city;
  final int price; // in US dollars
  final String details;

  const PartnerOffice(this.name, this.city, this.price, this.details);
}

// One exam subject the student can choose
class PartnerSubject {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<PartnerOffice> offices;

  const PartnerSubject({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.offices,
  });
}

const List<PartnerSubject> kPartnerSubjects = [
  PartnerSubject(
    title: 'Project Management Associate',
    subtitle: 'Planning, scheduling and managing team projects',
    icon: Icons.account_tree_outlined,
    offices: [
      PartnerOffice('Global Career Academy', 'Online + Istanbul', 45,
          '3-hour exam, certificate valid for 3 years'),
      PartnerOffice('Horizon Training Institute', 'Ankara', 38,
          '2.5-hour exam, in-person at the institute'),
      PartnerOffice('Northgate Professional Center', 'Online', 32,
          '2-hour online exam with a live supervisor'),
    ],
  ),
  PartnerSubject(
    title: 'Professional English (Business)',
    subtitle: 'Reading, writing and speaking for the workplace',
    icon: Icons.translate_outlined,
    offices: [
      PartnerOffice('Bright Path Language Center', 'Istanbul', 50,
          'Written test + 10-minute speaking interview'),
      PartnerOffice('Horizon Training Institute', 'Ankara', 42,
          'Written test only, results in 3 days'),
    ],
  ),
  PartnerSubject(
    title: 'Digital Marketing Fundamentals',
    subtitle: 'Social media, ads, SEO and analytics basics',
    icon: Icons.campaign_outlined,
    offices: [
      PartnerOffice('Pixel & Co. Training', 'Online', 28,
          '90-minute online exam, certificate by email'),
      PartnerOffice('Global Career Academy', 'Online + Istanbul', 35,
          '2-hour exam with a small practical task'),
      PartnerOffice('Northgate Professional Center', 'Izmir', 30,
          'In-person exam on Saturdays'),
    ],
  ),
  PartnerSubject(
    title: 'Accounting & Finance Basics',
    subtitle: 'Bookkeeping, financial statements and budgeting',
    icon: Icons.calculate_outlined,
    offices: [
      PartnerOffice('National Technical Training Institute', 'Ankara', 40,
          '2-hour exam, calculator allowed'),
      PartnerOffice('University Continuing Education Center', 'Istanbul', 33,
          'Exam held on campus, certificate from the university'),
    ],
  ),
  PartnerSubject(
    title: 'Data Analysis with Excel',
    subtitle: 'Formulas, pivot tables and charts',
    icon: Icons.table_chart_outlined,
    offices: [
      PartnerOffice('Pixel & Co. Training', 'Online', 25,
          '90-minute practical exam on your own computer'),
      PartnerOffice('National Technical Training Institute', 'Ankara', 30,
          'Practical exam in the institute computer lab'),
      PartnerOffice('Bright Path Language Center', 'Istanbul', 27,
          'Practical exam, results the same day'),
    ],
  ),
  PartnerSubject(
    title: 'Workplace Readiness & Ethics',
    subtitle: 'Professional behavior, teamwork and ethics',
    icon: Icons.handshake_outlined,
    offices: [
      PartnerOffice('University Continuing Education Center', 'Istanbul', 20,
          '1-hour exam, certificate from the university'),
      PartnerOffice('Northgate Professional Center', 'Online', 22,
          '1-hour online exam'),
    ],
  ),
];