/// Detailed courses that ship with Vidya: plans in format 4 under
/// assets/plans, one file per module. Adding one imports its modules in
/// order; they merge by program title into one program, and adding it again
/// later updates it (notes the learner edited are kept).
library;

import 'curriculum.dart';

class BuiltInCourse {
  const BuiltInCourse({
    required this.title,
    required this.category,
    required this.about,
    required this.modules,
  });

  final String title;

  /// Category heading shown on the Course library tab.
  final String category;

  /// One line: who it is for and how long it takes.
  final String about;

  /// Asset paths of its modules, in order.
  final List<String> modules;
}

/// Ordered category headings for the Course library tab.
const builtInCategories = <String>[
  'NHS & healthcare',
  'Data, AI & digital',
  'Projects, operations & finance',
  'Leadership, communication & career',
  'Working in Germany',
  'Everyday skills',
];

/// Filters [builtInCourses] by optional [category] and case-insensitive
/// substring [query] across title, description, and category.
List<BuiltInCourse> filterBuiltInCourses({String query = '', String? category}) {
  final q = query.trim().toLowerCase();
  return [
    for (final b in builtInCourses)
      if ((category == null || category.isEmpty || b.category == category) &&
          (q.isEmpty ||
              b.title.toLowerCase().contains(q) ||
              b.about.toLowerCase().contains(q) ||
              b.category.toLowerCase().contains(q)))
        b,
  ];
}

const builtInCourses = <BuiltInCourse>[
  BuiltInCourse(
    title: 'NHS administrator (Band 2 to 4)',
    category: 'NHS & healthcare',
    about: 'How the NHS works, its values, information safety, medical words, bookings and waiting times, letters, Microsoft 365, difficult calls, equality and the application. Free sources first.',
    modules: [
      'assets/plans/nhs-admin/module-1.json',
      'assets/plans/nhs-admin/module-2.json',
      'assets/plans/nhs-admin/module-3.json',
      'assets/plans/nhs-admin/module-4.json',
      'assets/plans/nhs-admin/module-5.json',
      'assets/plans/nhs-admin/module-6.json',
      'assets/plans/nhs-admin/module-7.json',
      'assets/plans/nhs-admin/module-8.json',
      'assets/plans/nhs-admin/module-9.json',
      'assets/plans/nhs-admin/module-10.json',
    ],
  ),
  BuiltInCourse(
    title: 'NHS and HSC digital roles',
    category: 'NHS & healthcare',
    about: 'From admin into digital and data: national systems, data rules, Excel to Power BI, service desk, cyber security, clinical coding, clinical safety and projects. Free sources first.',
    modules: [
      'assets/plans/nhs-digital/module-1.json',
      'assets/plans/nhs-digital/module-2.json',
      'assets/plans/nhs-digital/module-3.json',
      'assets/plans/nhs-digital/module-4.json',
      'assets/plans/nhs-digital/module-5.json',
      'assets/plans/nhs-digital/module-6.json',
      'assets/plans/nhs-digital/module-7.json',
      'assets/plans/nhs-digital/module-8.json',
      'assets/plans/nhs-digital/module-9.json',
    ],
  ),
  BuiltInCourse(
    title: 'NHS leadership',
    category: 'NHS & healthcare',
    about: 'The Healthcare Leadership Model, development you can start now, and using it at work.',
    modules: [
      'assets/plans/nhs-leadership/module-1.json',
      'assets/plans/nhs-leadership/module-2.json',
      'assets/plans/nhs-leadership/module-3.json',
    ],
  ),
  BuiltInCourse(
    title: 'NHS referral to treatment (RTT) in depth',
    category: 'NHS & healthcare',
    about: 'The national clock rules case by case, validation, and managing waiting lists.',
    modules: [
      'assets/plans/nhs-rtt/module-1.json',
      'assets/plans/nhs-rtt/module-2.json',
      'assets/plans/nhs-rtt/module-3.json',
    ],
  ),
  BuiltInCourse(
    title: "Service users' rights and care",
    category: 'NHS & healthcare',
    about:
        'Rights and consent, safeguarding, the Mental Capacity Act, accessible information and complaints.',
    modules: [
      'assets/plans/service-user-rights/module-1.json',
      'assets/plans/service-user-rights/module-2.json',
      'assets/plans/service-user-rights/module-3.json',
      'assets/plans/service-user-rights/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'NHS interview skills',
    category: 'NHS & healthcare',
    about: 'How NHS interviews work, answering with examples and values, and practice rounds by role.',
    modules: [
      'assets/plans/nhs-interviews/module-1.json',
      'assets/plans/nhs-interviews/module-2.json',
      'assets/plans/nhs-interviews/module-3.json',
    ],
  ),
  BuiltInCourse(
    title: 'Project coordinator and administrator',
    category: 'Projects, operations & finance',
    about: 'The role, planning, RAID and change logs, status reports, meetings and stakeholders.',
    modules: [
      'assets/plans/project-coordinator/module-1.json',
      'assets/plans/project-coordinator/module-2.json',
      'assets/plans/project-coordinator/module-3.json',
      'assets/plans/project-coordinator/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'PRINCE2 and project qualifications',
    category: 'Projects, operations & finance',
    about: 'PRINCE2 7, the Foundation and Practitioner exams, APM PFQ, Agile and Scrum, and a study plan.',
    modules: [
      'assets/plans/prince2/module-1.json',
      'assets/plans/prince2/module-2.json',
      'assets/plans/prince2/module-3.json',
    ],
  ),
  BuiltInCourse(
    title: 'The UK driving test',
    category: 'Everyday skills',
    about: 'Provisional licence, theory and hazard perception, the practical test, and a lesson plan.',
    modules: [
      'assets/plans/driving-test/module-1.json',
      'assets/plans/driving-test/module-2.json',
      'assets/plans/driving-test/module-3.json',
      'assets/plans/driving-test/module-4.json',
      'assets/plans/driving-test/module-5.json',
    ],
  ),
  BuiltInCourse(
    title: 'Data protection, information governance and cyber awareness',
    category: 'Data, AI & digital',
    about: 'UK GDPR, NHS confidentiality and Caldicott, records retention, and phishing and password safety, for NHS and office jobs.',
    modules: [
      'assets/plans/info-gov-cyber/module-1.json',
      'assets/plans/info-gov-cyber/module-2.json',
      'assets/plans/info-gov-cyber/module-3.json',
      'assets/plans/info-gov-cyber/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Data skills at work: Excel, Power BI and SQL',
    category: 'Data, AI & digital',
    about: 'Excel trackers and forecasts, cleaning data and Power Query, Power BI reports, SQL basics and honest charts.',
    modules: [
      'assets/plans/data-skills/module-1.json',
      'assets/plans/data-skills/module-2.json',
      'assets/plans/data-skills/module-3.json',
      'assets/plans/data-skills/module-4.json',
      'assets/plans/data-skills/module-5.json',
    ],
  ),
  BuiltInCourse(
    title: 'AI at work, safely',
    category: 'Data, AI & digital',
    about: 'Generative AI limits, prompting and Copilot Chat, UK and NHS rules on AI and data, and automation awareness.',
    modules: [
      'assets/plans/ai-at-work/module-1.json',
      'assets/plans/ai-at-work/module-2.json',
      'assets/plans/ai-at-work/module-3.json',
      'assets/plans/ai-at-work/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Quality improvement and Lean',
    category: 'Projects, operations & finance',
    about: 'The Model for Improvement and PDSA, process mapping and waste, root causes, run charts and SPC, demand and capacity, and sustaining change.',
    modules: [
      'assets/plans/quality-improvement/module-1.json',
      'assets/plans/quality-improvement/module-2.json',
      'assets/plans/quality-improvement/module-3.json',
      'assets/plans/quality-improvement/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'IT service management and business analysis',
    category: 'Data, AI & digital',
    about: 'ITIL 4 basics, tickets and knowledge articles, business analysis, UAT and go-lives, and training users.',
    modules: [
      'assets/plans/service-ba/module-1.json',
      'assets/plans/service-ba/module-2.json',
      'assets/plans/service-ba/module-3.json',
      'assets/plans/service-ba/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'ERP and procurement',
    category: 'Projects, operations & finance',
    about: 'ERP and Oracle basics, purchase-to-pay and three-way match, stock control, the Procurement Act 2023 and fraud checks.',
    modules: [
      'assets/plans/erp-procurement/module-1.json',
      'assets/plans/erp-procurement/module-2.json',
      'assets/plans/erp-procurement/module-3.json',
      'assets/plans/erp-procurement/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Corporate essentials and workplace awareness',
    category: 'Leadership, communication & career',
    about: 'Equality and workplace rights, health and wellbeing, plain English and accessibility, communication, business cases, budgets and Agile.',
    modules: [
      'assets/plans/corporate-essentials/module-1.json',
      'assets/plans/corporate-essentials/module-2.json',
      'assets/plans/corporate-essentials/module-3.json',
      'assets/plans/corporate-essentials/module-4.json',
      'assets/plans/corporate-essentials/module-5.json',
    ],
  ),
  BuiltInCourse(
    title: 'Future-proof career roadmap',
    category: 'Leadership, communication & career',
    about: 'Growing skills, six career paths from an admin base with the Vidya courses to take in order, a 12-month plan and staying current.',
    modules: [
      'assets/plans/career-roadmap/module-1.json',
      'assets/plans/career-roadmap/module-2.json',
      'assets/plans/career-roadmap/module-3.json',
      'assets/plans/career-roadmap/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Medical terminology and clinical coding',
    category: 'NHS & healthcare',
    about: 'Medical word building, abbreviations and clinic letters, then clinical coding with ICD-10, OPCS-4 and SNOMED CT, payment and coder careers.',
    modules: [
      'assets/plans/medical-coding/module-1.json',
      'assets/plans/medical-coding/module-2.json',
      'assets/plans/medical-coding/module-3.json',
      'assets/plans/medical-coding/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Team leader and line manager',
    category: 'Leadership, communication & career',
    about: 'From colleague to team leader: rotas and working time, one-to-ones and appraisals, absence and wellbeing, performance, conduct and fair recruitment.',
    modules: [
      'assets/plans/team-leader/module-1.json',
      'assets/plans/team-leader/module-2.json',
      'assets/plans/team-leader/module-3.json',
      'assets/plans/team-leader/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Workflow automation with Power Automate',
    category: 'Data, AI & digital',
    about: 'Choose what to automate, build cloud flows, desktop flows and Office Scripts, and run them safely with error handling, handover and data rules.',
    modules: [
      'assets/plans/workflow-automation/module-1.json',
      'assets/plans/workflow-automation/module-2.json',
      'assets/plans/workflow-automation/module-3.json',
      'assets/plans/workflow-automation/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'EPR systems and becoming a digital trainer',
    category: 'Data, AI & digital',
    about: 'Electronic patient records and NHS digitisation, working safely with EPRs, go-live as a superuser, and designing, delivering and evaluating EPR training.',
    modules: [
      'assets/plans/epr-trainer/module-1.json',
      'assets/plans/epr-trainer/module-2.json',
      'assets/plans/epr-trainer/module-3.json',
      'assets/plans/epr-trainer/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Conscious decision-making at work',
    category: 'Leadership, communication & career',
    about: 'Spot bias and noise, use options appraisal, weighted criteria and pre-mortems, check data and AI before relying on it, and choose a career path with a clear head.',
    modules: [
      'assets/plans/decision-making/module-1.json',
      'assets/plans/decision-making/module-2.json',
      'assets/plans/decision-making/module-3.json',
      'assets/plans/decision-making/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Reading where money and jobs are going',
    category: 'Leadership, communication & career',
    about: 'Read UK, Northern Ireland, German and EU jobs data, trace public spending and company filings, and turn labour-market signals into a clear career plan.',
    modules: [
      'assets/plans/market-signals/module-1.json',
      'assets/plans/market-signals/module-2.json',
      'assets/plans/market-signals/module-3.json',
      'assets/plans/market-signals/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Working alongside AI agents and new systems',
    category: 'Data, AI & digital',
    about: 'Tell AI agents apart from chatbots, keep humans in control, check outputs and security risks, apply UK, NHS and EU/German rules, and guide teams through new systems.',
    modules: [
      'assets/plans/ai-agents/module-1.json',
      'assets/plans/ai-agents/module-2.json',
      'assets/plans/ai-agents/module-3.json',
      'assets/plans/ai-agents/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Confidence, presence and influence',
    category: 'Leadership, communication & career',
    about: 'Build confidence and assertive habits, write clear briefings and decision papers, present to senior stakeholders, handle disagreement, negotiate, and adapt across UK and German norms.',
    modules: [
      'assets/plans/confidence-influence/module-1.json',
      'assets/plans/confidence-influence/module-2.json',
      'assets/plans/confidence-influence/module-3.json',
      'assets/plans/confidence-influence/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Thriving in different workplaces',
    category: 'Leadership, communication & career',
    about: 'Compare public sector, corporate and start-up cultures, know UK and NI workplace rights, work well in hybrid and remote teams, and collaborate across UK and German/EU norms.',
    modules: [
      'assets/plans/workplaces/module-1.json',
      'assets/plans/workplaces/module-2.json',
      'assets/plans/workplaces/module-3.json',
      'assets/plans/workplaces/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Finance basics for budget holders',
    category: 'Projects, operations & finance',
    about: 'Read budgets, forecasts, variances and core financial statements, follow public and corporate financial controls, and check value for money with UK, NHS and German/EU basics.',
    modules: [
      'assets/plans/budget-finance/module-1.json',
      'assets/plans/budget-finance/module-2.json',
      'assets/plans/budget-finance/module-3.json',
      'assets/plans/budget-finance/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Networking and personal brand',
    category: 'Leadership, communication & career',
    about: 'Build a confidential work portfolio, protect privacy online, prepare informational chats and mentoring, and tailor your bio, CV and follow-ups for UK and German/EU employers.',
    modules: [
      'assets/plans/networking-brand/module-1.json',
      'assets/plans/networking-brand/module-2.json',
      'assets/plans/networking-brand/module-3.json',
      'assets/plans/networking-brand/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'Working in Germany',
    category: 'Working in Germany',
    about: 'Check degree recognition, visas, the EU Blue Card and Chancenkarte, prepare German applications and contracts, and understand tax, social security and settling in Nuremberg.',
    modules: [
      'assets/plans/working-germany/module-1.json',
      'assets/plans/working-germany/module-2.json',
      'assets/plans/working-germany/module-3.json',
      'assets/plans/working-germany/module-4.json',
    ],
  ),
  BuiltInCourse(
    title: 'German for work: first steps',
    category: 'Working in Germany',
    about: 'Build practical A1–A2 German for working life: greetings, formal and informal register, numbers, dates and scheduling, office, IT and healthcare vocabulary, reading job adverts and free study tools.',
    modules: [
      'assets/plans/german-for-work/module-1.json',
      'assets/plans/german-for-work/module-2.json',
      'assets/plans/german-for-work/module-3.json',
      'assets/plans/german-for-work/module-4.json',
    ],
  ),
];

/// Reads and checks every module of [course] before anything is imported,
/// so a broken file adds nothing.
Future<List<CurriculumPlan>> loadBuiltIn(
  BuiltInCourse course,
  Future<String> Function(String asset) read,
) async => [for (final m in course.modules) parseCurriculum(await read(m))];
