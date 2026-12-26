# Changelog

## Unreleased

- **Practice game: Who's next.** On the **NHS administrator (Band 2 to 4)**, **Project coordinator and administrator** and **Service users' rights and care** program pages. Triage made-up desk inboxes by picking which message goes first, then handle complaints, PALS enquiries, e-RS Appointment Slot Issues, encrypted NHSmail (`[secure]`), phishing emails, missing NHS numbers, interpreting needs, shared-login requests, leave cover and routine filing. Every rule cites a verified source from NHS England, NHS England Digital, the NHS Constitution, the National Data Guardian, the NCSC, the ICO, the Care Act 2014 or Microsoft Support. Like the other practice games, it has a starting check, fresh cases every run, feedback after each choice, and a reflection saved to your notes. Works offline, with no AI.
- **Brahma workflows can make a study card.** Inside Brahma, a workflow can turn text it read into a card with a question, an answer and a deck, due today. A question the deck already has is left alone.
- **Practice game: Confidential call.** On the **NHS administrator (Band 2 to 4)**, **Data protection, information governance and cyber awareness** and **Service users' rights and care** program pages. Answer made-up desk calls and requests about patient records, family callers, curious colleagues, deceased patients, verbal SARs, third parties, urgent police and safeguarding calls, misdirected emails, scam callers, planning reports, supplier bids and public enquiries. Every rule cites a verified source from the Eight Caldicott Principles, NHS England's Confidentiality policy, the National Data Guardian, the ICO, UK GDPR, the Data Protection Act 2018 or the Care Act 2014. Like RTT clock and Clinic scheduler, it has a starting check, fresh cases every run, feedback after each choice, and a reflection saved to your notes. Works offline, with no AI.

## 0.14.0 (2026-12-23)

- **New Home.** The course you studied last leads the page, with its progress, its next step and one **Continue** button. Beside it, **Today** lists what waits (check-in, reviews due, courses past due). Your other courses are small tiles with an arrow to go straight on. Then comes one list of suggestions. Each says why it is there, and the **X** (Not for me) puts it away for good.
- **A calmer, more modern look.** Softer cards, one filled button that leads and tinted ones for the rest, a light phone menu, and two soft lights behind each page instead of the brush circle. Progress rings are easier to see in dark mode. A suggestion you put away fades while the rest close the gap. With reduced motion on, nothing moves.
- **Shorter menu:** **Home**, **All courses** (was Learn), **For you** (was the Suggestion inbox), **Accreditations** (new) and **More**. Progress, Achievements, Review, Skills, Portfolio, Notes and Settings are under **More**. Nothing was removed.
- **All courses is one list.** Your courses come first, with their progress; then all 30 built-in courses by category. One search looks through titles, descriptions and the courses inside. Filter by category, or by **Not started**, **In progress** and **Done**, each with its count. It replaces the two tabs.
- **For you picks courses by a fixed mix.** Up to ten: 40% like the ones you finished, 20% like the ones you started, 20% to go with the ones you added, and 20% new subjects. A group with nothing in it gives its share to the others. Each says why it is there. The choice is made on your device, with no AI.
- **New courses each week.** For you also picks from Microsoft Learn, MIT Learn and Open Library. Vidya looks once a week while it is open, or when you tap **Refresh now**, and shows the date. It is on by default. **Settings → New courses for you** turns it off for that device, and then it sends nothing. Each device has its own switch. Only set phrases that come with the app, such as "power bi", are ever sent: never your name, notes, progress or the titles you typed. Paid courses and books older than 15 years are left out. In each group, outside courses take turns with Vidya's own.
- **Undo for Not for me.** For you lists the courses and suggestions you put away, each with **Undo**. Ideas from your work log are not on that list.
- **Accreditations, a new page in the menu.** Certifications, memberships, university and free courses, and training providers from outside Vidya, for the UK and Germany, and some that count anywhere. Each says who awards it, what it costs, and how and when it was checked against its official page. Search, or filter by kind, country and **Free only**. Links open in your browser; Vidya never signs you up for anything. For you can suggest these courses too.
- **Progress** now also holds your level, quests, this week, job readiness, ready-by dates, career pathway and newest achievements, which were on Home.
- **Suggestions look for themselves once a day**, on your device, with no network and no AI. Before, they only appeared after you tapped **Check rules**. Nothing is added until you tap.
- **Not for me** now holds on all your synced devices, and choosing a career pathway suggests its next course straight away.
- Changing your career pathway swaps its suggested course for the new pathway's.
- Fixed: leaving a page straight after **Save** or **Add** no longer risks an unfinished save.
- Fixed: on phones, a short note at the bottom of the screen no longer covers the menu, so the menu can be tapped straight away.

## 0.13.1 (2026-12-23)

- **Practice game: Clinic scheduler.** On the **NHS administrator (Band 2 to 4)** and **NHS referral to treatment (RTT) in depth** program pages. Fill the last slot in made-up clinics from three waiting patients, then handle offers, cancellations, missed appointments and letters. Each result shows how long the patients waiting for a slot waited, and whether anyone went over 18 weeks who did not need to. The rules come from NHS England's National elective access policy, and each one names its section. Like RTT clock, it has a starting check, new cases every run, feedback after each choice, and a reflection you can save to your notes. Works offline, with no AI.
- **Course library tab on Learn:** **Learn** now has two tabs — **My learning** and **Course library (30)** — so every built-in course is visible, searchable, grouped into 6 categories, and shows **Add** or **Open** with progress.

## 0.13.0 (2026-12-19)

- **Withdrawn-plan notice (Gap D1):** if Udyoga withdraws a study plan after you added it, Home now shows a plain-English notice with a Dismiss button, and your local copy and progress stay untouched.
- **Dossier AI approval:** AI-suggested employer facts now open in a Review dialog showing each quote, source title, web address and date before anything is saved.
- **Shared learning vault (Part C):** import notes from `bridge_learning_notes` sync or `shared-learning-notes.json`, and export your notes as individual Markdown files with YAML frontmatter.
- **Unified suggestion inbox (Part C):** rules-based suggestions work completely offline, optional daily AI review scrubs emails, phone numbers and UK postcodes before sending, and every item keeps its source link/date and waits for Approve or Reject.
- **Across Brahma today:** Home now shows compact daily summaries from other synced Brahma apps and publishes Vidya's own summary.
- **Older-schema sync protection:** bumped `brahma_core` to add `SyncSchemaTooOldException` and minimum-schema checks on same-app sync envelopes.
- Fixed: the 10 pre-existing Windows-only test failures.

## 0.12.0 (2026-12-18)

- **New course: Conscious decision-making at work** (16.5 hours, 4 modules). Spot bias and noise, compare options with options appraisal, weighted criteria and pre-mortems, check data and AI output before relying on it, and choose a career path with a clear head. Every fact is sourced and was checked by a second reviewer.
- **New course: Reading where money and jobs are going** (16 hours, 4 modules). Read UK, Northern Ireland, German and EU jobs data, follow public spending and company annual reports, and turn labour-market signals into a practical career plan. Every fact is sourced and was checked by a second reviewer.
- **New course: Working alongside AI agents and new systems** (16.5 hours, 4 modules). Understand how AI agents differ from chatbots, keep human oversight and prompt hygiene, apply UK, NHS and EU/German workplace rules, and help teams adopt new systems safely. Every fact is sourced and was checked by a second reviewer (one optional CIPD link could not be re-fetched due to a Cloudflare check and is marked UNVERIFIED).
- **New course: Confidence, presence and influence** (16 hours, 4 modules). Build assertiveness and speaking-up habits, write clear briefings and decision papers, present to senior stakeholders, and handle pushback, negotiation and cross-cultural norms. Every fact is sourced and was checked by a second reviewer.
- **New course: Thriving in different workplaces** (16 hours, 4 modules). Compare public sector, corporate and start-up/SME workplaces, navigate UK and NI employment rights, work well in hybrid and remote teams, and adapt across UK and German/EU norms. Every fact is sourced and was checked by a second reviewer.
- **New course: Finance basics for budget holders** (16 hours, 4 modules). Read budgets, forecasts, variances and core financial statements, understand public and corporate governance and fraud controls, and assess value for money with UK, NHS and German/EU basics. Every fact is sourced and was checked by a second reviewer.
- **New course: Networking and personal brand** (16 hours, 4 modules). Keep a confidential work portfolio, manage online presence and privacy, run informational interviews and mentoring, and adapt profiles, CVs and references for UK and German/EU employers. Every fact is sourced and was checked by a second reviewer.
- **New course: Working in Germany** (16 hours, 4 modules). Navigate degree recognition, visas, the EU Blue Card and Chancenkarte, German applications, contracts and employee rights, taxes, social security and settling in Nuremberg. Every fact is sourced and was checked by a second reviewer.
- **New course: German for work: first steps** (16 hours, 4 modules). Practical A1–A2 German for working life: CEFR levels, polite register, numbers, dates and appointments, office, IT and healthcare vocabulary, reading job adverts and free study tools. Checked by a second reviewer (5 links — `coe.int` Table 2 web page and 4 `bamf.de` pages — returned HTTP 403 on re-fetch and are marked UNVERIFIED).
- **Career roadmap update:** paths A–F now include the new Batch 3 courses, and **Path G: Moving to work in Germany** (112.5 hours) joins the roadmap and Career pathway selector.
- Fixed: the Windows installer now closes any running copy of Vidya (including processes holding its DLLs) before replacing files, avoiding the "DeleteFile failed; code 5" error on `camera_desktop_plugin.dll`.
- Fixed: key terms written with `"definition"` (used by 12 newer built-in courses and Batch 3) now appear in lessons instead of being skipped.

## 0.11.0 (2026-12-17)

- **Daily check-in:** a card on Home asks what you learned today. Each line is saved as a note tagged "learned", so it syncs and counts like any note.
- **Weekly review:** this week's learning, time, topics finished and quizzes under 70% to revisit, with Copy as text.
- **Career pathway:** pick one of the six routes from the career roadmap. Home shows your stage; the Career pathway page shows the route, with Add this course on each stage.
- **New quest:** Retake a quiz you scored under 70%.
- **Reminders on Windows too,** and at most one a day: the daily check-in and the Sunday weekly review join card reviews. Each has its own switch in Settings, on by default once reminders are on. The Windows uninstaller now removes Vidya's notification settings.
- Fixed: the Windows Start menu shortcut described Vidya as "Personal finance".

## 0.10.0 (2026-12-17)

- **Career roadmap update:** the six career paths now include the four new courses, with new path totals.
- **Built-in course: EPR systems and becoming a digital trainer.** What an EPR is, frontline digitisation targets, interoperability in plain words, EPR systems across the UK, clinical safety (DCB0129 and DCB0160), data quality, smartcards and downtime, superusers, go-live and cutover, ADDIE, quick reference guides, classroom and floorwalking, Kirkpatrick evaluation, and EPR trainer, analyst and clinical systems careers. Four modules, checked by a second reviewer.
- **Built-in course: Workflow automation with Power Automate.** Process mapping and choosing what to automate, Power Automate licensing, cloud flows with Forms, Excel, SharePoint, Outlook and Teams, conditions and approvals, desktop flows (RPA), Office Scripts, error handling and runbooks, ownership and handover, data policies and patient data rules, and certifications. Four modules, checked by a second reviewer.
- **Built-in course: Team leader and line manager.** Moving from colleague to supervisor, NHS leadership programmes and management qualifications, fair rotas within working time rules, one-to-ones, SMART objectives and appraisals, delegating and coaching, sickness absence, fit notes and return-to-work, wellbeing and reasonable adjustments, difficult conversations, discipline and grievance (Acas Code, LRA in Northern Ireland) and fair recruitment with right to work checks. Four modules, checked by a second reviewer.
- **Built-in course: Medical terminology and clinical coding.** Medical word building, body systems, abbreviations and their risks, specialties and reading clinic letters safely; clinical coding with ICD-10, OPCS-4 and SNOMED CT in the free NHS browsers, the coding process, standards and audit, HRGs and the NHS Payment Scheme, coder careers, the NCCQ exam and four-nation differences. Four modules, checked by a second reviewer.

## 0.9.0 (2026-12-17)

- **Built-in course: Future-proof career roadmap.** Ties every built-in course into one order. Which skills UK and NHS evidence says are growing, six career paths from an admin base (digital and EPR, data, project support, improvement, procurement and ERP, team leader) with the courses to take and their hours, Agenda for Change pay as a guide, a 12-month plan at 8 to 10 hours a week, funded routes by nation, UK ENIC, professional bodies, an evidence portfolio and quarterly reviews. Four modules, checked by a second reviewer.
- **Built-in course: Corporate essentials and workplace awareness.** The Equality Act 2010 and reasonable adjustments, contracts, flexible working and grievances (with the Employment Rights Act 2025 changes and their dates), risk assessment, screen work, stress and mental health awareness, plain English and accessible documents, sustainability and net zero, emails, meetings, presenting and feedback, the Five Case Model, budget tracking, and Agile and Scrum. Practical tasks use made-up data. Five modules, checked by a second reviewer.
- **Fix:** course reading lists now show every price. Before, a reference marked "free (account needed)" or priced in dollars or "+ VAT" showed no Free or Paid label at all.
- **Built-in course: ERP and procurement.** What ERP is and how Oracle E-Business Suite and Oracle Fusion Cloud fit, supplier and item master data, purchase-to-pay with three-way match, approvals and segregation of duties, reorder points, min-max and stocktakes, the Procurement Act 2023 and current thresholds, NHS Counter Fraud Authority advice on bank-detail change fraud, and CIPS and Oracle career routes. Practical tasks use made-up data. Four modules, checked by a second reviewer.
- **Built-in course: IT service management and business analysis.** ITIL 4 basics (incidents, problems, changes, service desk and service levels), writing tickets, escalations and knowledge articles, business analysis (stakeholders, user stories, MoSCoW, process models and gap analysis), supporting go-lives with UAT, superusers and training needs analysis, and digital career routes with dated prices (ITIL 4 Foundation, BCS Business Analysis, IIBA ECBA, FEDIP). Practical tasks use made-up data. Four modules, checked by a second reviewer.
- **Built-in course: Quality improvement and Lean.** The Model for Improvement and PDSA cycles, process mapping, the eight wastes, fishbone and five whys, run charts and SPC (QSIR and Making Data Count), demand and capacity for clinics, engaging people and sustaining change, and the QSIR and Lean Six Sigma routes with dated prices. Practical tasks use made-up clinic and office data. Four modules, checked by a second reviewer.
- **Built-in course: AI at work, safely.** What generative AI is and its limits, checking outputs, Copilot Chat and prompting for letters, summaries and tables, keeping personal and patient data out of public tools, ICO, GOV.UK AI Playbook and NHS guidance (including ambient scribes and the 2026 change to automated decision-making rules), automation awareness, and optional credentials. Practical tasks use made-up text. Four modules, checked by a second reviewer.
- **Built-in course: Data skills at work: Excel, Power BI and SQL.** Excel tables, validation, XLOOKUP, PivotTables and simple forecasts; data quality and Power Query; Power BI along the PL-300 path; SQL SELECT, GROUP BY and JOIN in a free browser tool; honest charts and SPC charts (NHS Making Data Count); and routes such as exams and apprenticeships. Practical tasks use made-up clinic and procurement data. Five modules, checked by a second reviewer.
- **Built-in course: Data protection, information governance and cyber awareness.** UK GDPR and the Data Protection Act 2018 (lawful bases, rights, subject access requests, the 72-hour breach rule), the duty of confidentiality, the Caldicott Principles and the data security standards, the NHS Records Management Code and secure disposal, and phishing, passwords and 2-step verification. Each lesson says why it matters for jobs and how to use it in an NHS or company office. Optional paid certificates are listed with prices. Four modules, checked by a second reviewer.

## 0.8.0 (2026-12-16)

- **Practice game: RTT clock.** On the **NHS referral to treatment (RTT) in depth** and **NHS administrator (Band 2 to 4)** program pages. Made-up patients come with dated events; you start, keep, stop or nullify the 18-week clock, and see the weeks each one waited and whether it went over 18 weeks. Before you play, the goal and the deciding rules are shown, each linked to the October 2022 GOV.UK rules suite. After each choice you see what it changed, what the rules say and why. Every run is a new variant. A short starting check, with no hints, comes first; a new check, on patients you have not seen, opens after three practice runs and shows your change. After a run, a reflection question; **Save to notes** adds your answer to a "Practice journal" note. The last five results are kept, and a run left open can be continued or restarted after Vidya is closed. Works offline, with no AI. Database schema 14: a new table for runs; nothing else changes.
- **Built-in course: The UK driving test.** Provisional licence and eyesight rules, the theory test and hazard perception, the Highway Code (including the 2022 hierarchy of road users), the practical test with the official show me, tell me questions, and a 20-lesson plan mapped to DVSA's 27 skills. Five modules, checked against GOV.UK and DVSA by a second reviewer.
- **Built-in course: PRINCE2 and project qualifications.** PRINCE2 7, the Foundation and Practitioner exams (format, prerequisites and dated prices; paid exams are optional), the APM Project Fundamentals Qualification, the Agile Manifesto and Scrum Guide, and a four-week Foundation study plan. Three modules, checked by a second reviewer.
- **Fix:** the **Start from a template** sheet now scrolls when the course list is taller than the window; before, the last entries were cut off.
- **Built-in course: Project coordinator and administrator.** The project support role, scope and schedules, RAID, change and action logs, status reports with RAG ratings, meetings, minutes and stakeholders, from the government project delivery standard (GovS 002), APM and NHS QSIR material. Four modules, checked by a second reviewer.
- **Built-in course: NHS interview skills.** How NHS shortlisting and interviews work (including NHS Jobs invites), STAR answers that show the NHS values, and practice sets for admin, booking, digital and leadership roles that use Vidya's story bank, drills and mock interviews. Three modules, checked by a second reviewer.
- **Built-in course: Service users' rights and care.** The NHS Constitution and consent, safeguarding adults and children (including Prevent), the Mental Capacity Act 2005 and deprivation of liberty, accessible information, complaints and advocacy. Four modules, checked against legislation.gov.uk and GOV.UK by a second reviewer.
- **Built-in course: NHS referral to treatment (RTT) in depth.** The October 2022 national clock rules worked through made-up patients, RTT validation, and waiting-list management with the national targets. Three modules, sources checked by a second reviewer.
- **Built-in course: NHS leadership.** The Healthcare Leadership Model (with its self-assessment), NHS leadership development you can start now, and using the model in applications, appraisals and 360 feedback. Three modules, sources checked by a second reviewer.
- **Detailed course for a job.** A job program with criteria (for example one from your career file) has **Detailed course for this job**. It fills in the job's person specification and where your work stands on each point, weakest first, then your AI writes lessons aimed at the gaps. Nothing is sent until you choose to.
- **Setup questions.** Making a plan with AI now asks how you learn best and what you already hold (for example a typing speed or a qualification), so the plan sets the pace and starting point.

## 0.7.0 (2026-12-16)

- **Second built-in course: NHS and HSC digital roles.** For admin staff moving into digital and data jobs. Nine modules (the NHS and HSC digital landscape, data and information governance, Excel to Power BI, service desk and ITIL basics, cyber security, clinical coding, digital clinical safety, project and change basics, and moving from admin to digital): 36 lessons with tests, sources checked by a second reviewer.
- **First built-in course: NHS administrator (Band 2 to 4).** In **Start from a template**, under Detailed courses. Ten modules (how the NHS is organised, NHS values, information governance, medical terminology, appointments and RTT waiting times, typing, minutes and letters, Microsoft 365, customer service and difficult calls, equality and inclusion, and the application itself): 40 lessons with tests, every fact linked to an official source and checked by a second reviewer. Lessons are marked as written by AI; check against the linked page.
- **Detailed courses.** A course plan can now hold whole lessons: what you will be able to do, full notes, key terms and a worked example, each marked when written by AI. The program page shows the job it is for, the person specification it covers, the hours, a weekly schedule and the training that follows the job. Each reference shows the part to read, whether it is free or its price, and whether its site is a checked source. Plan format 4.
- **Course links checked monthly.** Vidya opens each reference link once a month, one a second, and marks a link that fails twice or whose page has changed. On by default; Settings, Course links has the switch and **Check links now**.

## 0.6.2 (2026-12-16)

- **Signed updates.** Each release's checksum list is now signed with Vidya's own publisher key. The in-app updater checks the signature, and that it names Vidya and this version, before it downloads the installer; an unsigned or mismatched release is refused with the reason. Updating from 0.6.1 works inside the app; 0.6.0 and older must be updated by hand once.

## 0.6.1 (2026-12-16)

- Updates install inside Vidya (Android, Windows and Linux), with no browser. At start, a newer version is offered: Update downloads it with progress, checks it against the release's checksums, then runs the installer (on Android, the system asks you to confirm). Settings, About has **Check for updates**. This starts with the next version: 0.6.0 must be updated by hand once.
- **Next up has Done and Skip.** Tick an item done, or skip it, straight from Home. A skipped item is kept under **Set aside** on its topic, with **Use again**; a plan sent again does not bring it back.
- **Job adverts are no longer study items.** A plan link to a single job advert (NHS Jobs, Trac, LinkedIn, Indeed and others) is left out of the course, and one already added never shows as Next up. Adverts close; Udyoga keeps track of them.

## 0.6.0 (2026-12-15)

- From your work: Vidya reads Sachiva's work log and suggests topics for gaps and frequent work, matching courses or a new "From my work" course. Add, Not now or Never; nothing changes without a tap. Work-log entries count as framework evidence. Database schema 13.
- Camera setup check: lists every camera on the device and opens the one you choose (kept on this device). When a camera gives no picture, the check stops and shows the reason the system gave.

## 0.5.0 (2026-12-01)

- Linux release: the build installs GStreamer for the audio player.
- Framework page: each standard rated more than once shows a line chart of its last 12 ratings (read out as words for screen readers). Story cards' `tags` and `happened` are kept when a plan is imported from a file, not only when Udyoga shares it, so they evidence the framework too; kept in a synced setting per goal, no database change.
- Job readiness uses the new results: drill scores show out of 5 with the out-of-8 score beside them ("Drill 4/5 (6/8)"), in readiness and Before the interview; the weak reason reads "Latest drill under 4/5". A topic's latest exam shows as an exam with its date and is judged on the exam's own pass mark. A stress test counts for the criteria its `criteria` name: passed is medium evidence (self-rated: the row is weak, "Only self-rated passes so far", never covered by it alone); a high-risk row left untouched, or a low rating, is low ("Latest stress test or capstone not passed"). A capstone counts the same way for the criteria its drills test. Each opens its page. No database change.
- Resume: the topic page shows **Resume exam (12:30 left)** while an exam attempt is under way on this device (counting down), or **Finish marking the exam** once handed in. A capstone sitting under way is now kept on the device too (local settings, never synced, like exams): the card says **Resume capstone** with the drill and time so far, and the page offers **Resume sitting** (the clock keeps running from the start, earlier drills keep their scores) or **Start again**. Leaving mid-sitting no longer drops it.
- Stress tests: an optional `retakeDays` (0–60, format 3, additive) locks the next counted attempt until a date shown on the card and the brief, as exams do; **Practise anyway (not counted)** runs it without saving. The AI plan prompt explains it.
- Markdown: plan notes (such as an exam's rules), topic details, stress-test briefs and rubrics, drill rubrics and a task's "done when" line render as Markdown: headings, lists, bold and italic, links, tables and code. A wide table scrolls sideways in its own scroller; everything reads at twice the text size and with a screen reader. A link shows its full address and opens only after **Open** (web and email links only); images are never fetched, their alt text shows instead. Text that cannot be laid out is shown as written. Saved notes open for reading, with **Edit** to change them. Uses flutter_markdown_plus (BSD-3-Clause) and package:markdown (BSD-3-Clause).
- Exam mode: a plan can make a topic's quiz a timed exam (format 3, optional `exam` block: `minutes` 1–300, `passPercent` 1–100, `retakeDays` 0–60, `shuffle`), and tag each question with the `topic` it tests. The timer never pauses and hands the exam in by itself at zero; no feedback until the end; questions shuffled when set. The report card gives the score, pass or fail against the exam's own pass mark, time taken, questions answered, a breakdown per topic, a "study these first" list and every answer with its explanation. Missed questions become review cards as before. A wait between attempts locks the next one until a date shown on the topic and course pages; **Practise anyway (not counted)** never counts as an attempt. A "seen before" warning when the pool is small or questions repeat from an earlier attempt. Exam scores are charted on the topic. The time left is announced to screen readers at set points; charts respect reduced motion. Attempts are kept as results with a detail (no database change). Quizzes without `exam` work exactly as before.
- Exams: an optional `count` (1–100) draws that many questions per attempt, unasked ones first, then those asked longest ago; the report card gives the share seen in an earlier attempt, and a warning shows before starting only when the pool is under twice the count. An exam's quiz may hold up to 100 questions (practice quizzes still 20). An attempt in progress is kept on the device (local settings, never synced, no database change), so closing or killing the app loses nothing: it resumes with the time still running from the start, or is handed in if time ran out.
- Cross-examination: the interviewer has a **Challenging** panel (interview engine 0.5.0): "Firm panel: challenges claims, asks for evidence, interrupts politely. Never rude." Its follow-ups quote only your own words and press once on a vague reply; at levels 4 and 5 it interrupts politely. Vidya suggests starting at level 1 or 2 for a safe rehearsal. With an AI planning the follow-ups, the panel's tone limits go with the request. A plan drill may set `persona` (any engine panel name) and `ladder` (1–5); opening that drill in the interviewer chooses them for you, and you can still change them.
- After a challenging round, the debrief shows each spoken answer's delivery (pace, pauses, fillers, time to start, length, for the answer and each reply) beside the usual ranges, as information only, never a score. Kept as text with the round; no database change.
- Drill scores on the plan's 1–5 rubric scale: `round(score / 8 × 4) + 1` for the four-check self-rating, AI scores and Udyoga scores, in past attempts, on the drill, in the interviewer's drill list and in the debrief. Stored scores stay out of 8.
- Capstones: a plan topic or course may carry `capstone {drills, average, minimum, passesInRow, minutes}` (only `drills` needed). A card on the course and topic pages; **Start capstone** runs the drills back-to-back with one clock (shown, never stops you; over time is noted), each on its own panel, answered out loud and self-rated or with the interviewer. The result gives each drill out of 5, the average, the lowest, pass or fail, and the passes in a row ("1 of 2 passes in a row"; a fail starts again). Sittings are results with a detail (kind "capstone"), so no database change; the capstone is marked done once the run is reached.
- Stress tests: a plan topic item of type `scenario` (format 3, additive; also "stress test", "in-tray exercise") carries a brief, a made-up table (at most 8 columns, 60 rows, 200 characters a cell), the actions (act, escalate, leave, note by default), `minutes` 5–180, and per row an optional `risk` (high, medium, low), `expect` (one of the actions) and `why`. The runner shows the brief, then a countdown that never pauses and hands in at zero, with work in progress kept on the device so a killed app resumes from the original start. One card per row (each a screen-reader group, no sideways scrolling at large text): an action and a one-line reason. The result lists high-risk rows left untouched first, then expected-action matches with the model answer, the count per action and the time used, then the four-check self-rating (0–8, shown on 1–5). Done when no high-risk row is untouched and the rating is 5/8 or more. Attempts are results with a detail (kind "scenario"), so no database change; the topic and course pages show the last result. The AI plan prompt explains the item.
- Framework self-assessment: a plan may carry a `framework` (format 3, additive, on the program or one course): stages (at most 6), areas and standards (at most 40) with a descriptor per stage (up to 1000 characters), the criteria each feeds and the topics that teach it. A card on the goal page opens the **Framework** page: pick the target stage, rate each standard 0–4 (Not yet, Starting, Developing, Secure, Strong) with an optional note, dated, with the trend and history per standard. Evidence is Udyoga story cards whose `tags` name the standard (ids `nhs_lmf`, `nhs_hlm`, `nhs_values` and Udyoga's item ids; `-` and `_` alike). A standard rated 1 or less, or with no story, is listed under **Work on next** with its topics and makes the readiness rows its `criteria` name weak; a self-rating never covers a row. Draft frameworks show "Draft structure — check final wording". No 360, nothing shared. Ratings are results with a detail of kind "framework-rating", left out of stats and the history export; the framework and the chosen stage are synced prefs (no database change). The AI plan prompt explains the block.
- Large text: a progress meter's figure wraps instead of overflowing its row (seen on course pages at twice the text size).

- Linux: Vidya starts without mpv. libmpv is loaded only to play a video take; without it the playback screen says "Install mpv (libmpv) to play takes".
- Video takes: a camera clip moves into the private store in one rename and its temporary file is always deleted, also after a failed save; anything a crash left (half-moved clips, stale camera files in the temporary folder) is swept when Vidya next starts.
- Job journey stage packs: the later stages get tools. **Templates** (contact, follow-up, after, offer): informal-call request, call plan, polite chase, feedback request by criterion (the score per question and what a higher score needed), an optional UK thank-you, a starting-pay-point query, accept, decline, withdraw other applications and a notice letter. Short UK English, filled in from the journey and your details (the manager's name only if you entered it), each with its heads-ups; edit, then **Copy**, or **Open in Udyoga Conversations** when Udyoga is linked (a draft in Udyoga's message box; nothing is ever sent for you).
- **Offer checker**: band or grade, pay point, salary, hours, fixed term, probation, start date and notice, against dated Agenda for Change 2026/27 rule cards (promotion normally starts at the bottom of the new band; experience credit is discretionary, counts completed years and must be agreed in writing before you accept) and, for universities, a grade table where Vidya has one or the range you type. Says what is normal, what to ask and what to watch, flags the 2026/27 cards from 1 April 2027, and builds an evidence table for a higher starting point. Labelled "not legal advice".
- **Checks**: Udyoga's finalise checklist for the application when it has one (it now rides in the job journey), else Vidya's own list for the sector: ID, right to work, references (NHS to NHS covers 6 months, others 3 years), DBS and the Update Service, occupational health and an IAT note. Due dates and overdue warnings.
- **Joining, first 90 days and grow**: day-one list; who's who and acronyms as flashcards in spaced review; a mandatory training tracker; a 30/60/90 plan; probation review dates and prep; a weekly wins log whose entries go to the story bank in one tap; a monthly check-in (the review reminders include it when on); PDR prep; and next-role readiness, which makes a goal from the next band's criteria and opens Job readiness for it.
- Every factual line has its source and the day it was checked, or says "General advice". No database change: pack data lives in the journey's progress JSON.

- Video takes (optional): turn on **Record video for this round** (off every time, needs the camera on) and each kept answer is saved as a video with your own recording of it, with a red "Recording video" sign while it records. On this device only, in the app's private folder: never synced, backed up or sent to an AI (only the transcript is). Deleted after 14 days by default; **Settings → Interview video takes** changes the days, shows the space used and deletes them all. The debrief's **Watch this answer** opens the video beside your transcript and the criteria; tap a quoted line to jump to it. Linux now needs mpv's library (libmpv) to run.
- Job readiness: each goal has a **Job readiness** page (on the goal page, and as a card on Home for the goal with the nearest interview, else the latest role plan). One row per essential or desirable criterion, each with its evidence: topics linked to it (done or open), the latest quiz score on them, practice tasks, drill scores (yours and Udyoga's), linked stories, portfolio items and skills with matching words. Each row is covered, weak or missing. Covered needs one strong piece of your own work from the last 60 days: a done topic with a quiz of 70% or more, a task done with evidence, a drill of 5/8 or more, or a linked story with a done topic. Older work, a quiz under 70%, a drill under 5/8, or only planned items count as weak; no evidence at all is missing. AI never marks a row covered: a criterion's AI source, the "your CV shows this" flag and any status a plan sends are ignored.
- Readiness is shown as counts, not one percentage: "9 of 12 essential covered, 2 weak, 1 missing · desirable 3 of 5 · interview in 6 days". A **Next** button gives one step for the weakest essential row (take or retake a quiz, practise a drill, finish a task, write a story); each row opens to its evidence, and each piece opens its topic, drill, story, portfolio item or skill.
- Criteria typed in by hand: for a goal without criteria from Udyoga, add the rows of a person specification (essential or desirable) and pick the topics that work towards each. A plan sent again keeps those links.
- Weak and missing rows go back to Udyoga as a `readiness` list on the plan's progress report (format in the README), so Udyoga can turn them into drill cards. The other progress fields are unchanged. No database change.
- Before the interview now uses Job readiness's status rules, so both pages always agree on which criteria are weak or missing and in what order; each weak criterion shows its reason (only planned, low quiz, low drill and so on).
- The readiness report to Udyoga judges "recent" on your own calendar day, not the UTC day of the report time (a morning report in New Zealand no longer counts as the day before).

- Interview training: tap an interview drill on a topic page to practise it. It shows the question and the criterion it tests, a timer (2 minutes by default, ±30 seconds) and asks you to answer out loud. Vidya does not record sound (no recording package is in the app) and says so. Then rate yourself on four checks, 0–2 each: situation clear, own actions, result or impact, linked back to the criterion. The score (out of 8) is saved as a result on the topic and the drill; under 5 flags the drill as weak. Past attempts can be deleted. **Add drill** writes your own, tagged with a criterion.
- Scenario questions ("What would you do if…") get a guided frame, saved with the attempt: what I'd check first, staying within my role's scope, when I'd escalate, how I'd document or hand over.
- Practise in Udyoga: hands a drill to Udyoga's voice simulator by adding it to a `vidya.practise-requests` row in the shared progress table (format in the README). Udyoga lists it and runs it as a one-question voice round. A score Udyoga writes back in a `udyoga-practise-results` row shows on the drill.
- Story bank: Udyoga's story cards and your own stories, each stored once and shown as STAR or CAR (Context is the situation and task together), linked to criteria and drills.
- Before the interview: per goal, the weak criteria first (no drill or quiz evidence, then low scores; essential first), then the stories linked to them, then the drills (weak ones first), with an optional interview date and countdown (synced).
- After a real interview: a feedback log (date, employer and role, criteria and questions that went badly, notes) saved as a note, and each weak spot becomes a drill on a topic linked to that criterion, or on an "Interview follow-ups" topic.
- Database version 9: results gain the drill they are for and an attempt's detail; a new story table. The upgrade adds columns and a table only, so every row is kept.

- Find free resources: on a topic page (or from a course or a goal, for that course or role), one search asks Microsoft Learn, MIT Learn and Open Library at the same time. OpenLearn is link only: its feeds block apps, so a *Search OpenLearn* row opens OpenLearn's own search for the same words in your browser, and Vidya never fetches anything from open.edu. Each catalogue has its own progress line, and one that is down does not stop the others. Free results come first, each with its source, length, level, a free / free to audit / free to borrow / paid badge and its licence; one tap adds it as an item of the right type. Vidya keeps the link and those facts only, never the lesson text. The Microsoft Learn catalogue is kept on the device for a day; Open Library is asked at most 3 times a second and backs off when told to slow down.
- Paste any link when adding an item and tap the title button: Vidya reads the title from that one page (og:title or its title; YouTube and Vimeo through oEmbed) and guesses the type. If it cannot, you type the title.
- Each course, video, article or book item has a *Free or paid* badge you can correct, because "free" changes.
- Optional YouTube search with your own API key (Settings, *Data sources*), kept in this device's keychain and never synced. Settings lists every catalogue with its licence or terms.
- New direct dependency: `http` (BSD-3-Clause), already in the app through Brahma core.

- Quizzes: take a topic's quiz one question at a time (pick an option, type a short answer that is marked leniently or by you, or recall a card), with the explanation after each. The score is saved on the topic ("Last quiz: 80%") and each missed question becomes a review card in the course's deck, once, however often you retake. Add and edit questions by hand; with an AI connected for Ask AI, it can write a few, labelled AI and editable. Retaking a quiz earns experience once per topic.
- A topic is earned when its required items are done and, if it has a quiz, the last score is 70% or more. Ticking earlier still works with a short note.
- Practice tasks show their instructions and "done when" line, need an evidence link or a note to be done, and become a portfolio project in one tap.
- Next up: Home and each course show the next unfinished required item (then an unpassed quiz), skipping paused programs and dropped courses, with one tap to open it; a video or book shows "Resume at …". Calm when nothing is waiting.
- Weekly time target (Settings or Home): progress since Monday, no streaks, nothing lost for a quiet week. Time can be logged on a topic, and the topic page shows it.
- Settings, *Your history*: export programs, courses, topics with status, items done with takeaways, quiz and test scores, time and your own notes as Markdown or JSON.
- Notes made from plans (topic notes and study guides) are behind a *From plans* filter on Notes, so your own come first.
- An item a re-sent plan no longer has is set aside on its topic page, not deleted, and no longer counts; items you had done are never set aside; it comes back if the plan sends it again.
- Database version 8: sessions and tests can name a topic; items can be set aside. The upgrade keeps every row.

- Topic pages: tap a topic to open it. Each has its status (not started, studying, review, done), why it matters (the job criteria a plan links to it), its study items (course, video, article, book, practice task, quiz, interview drill or note, each with its own fields: where you stopped, a one-line takeaway, an evidence link), your own Markdown note, and a "Check yourself" list of its quiz and drills. The tick box stays on the course page. A topic whose required items are all done is earned; ticking it earlier asks for a short note.
- Study plans format 2: per-topic `items`, `quiz` and `drills`, plan `criteria` and `role`. Udyoga's role plans arrive with their criteria and items. Format 1 plans still import. A plan sent again updates its items in place and keeps what you marked done. The AI prompt asks for items, quizzes and drills.
- Study-guide notes from earlier plans are split into one note per topic, with their links as items, the first time this version opens. The guide notes are kept. Notes made from a plan earn no experience until you write in them.

- Study plans from your career file (the `settings/vidya-*.json` files Udyoga syncs) are offered on Home as "A study plan from your career file", one tap to add. Settings, *Plans from your career file*, can add them, and update them when the file changes, without asking; Udyoga's own plans still wait for a tap.
- A study plan Udyoga sends through sync is offered on Home and added in one tap; adding a re-sent plan updates the same program. What you finish and the skills you rate go back to Udyoga by themselves. Importing a plan file still works without sync.
- A plan card the re-sent plan no longer has (a story deleted in Udyoga) is set aside, not deleted: its reviews are kept, it is never due, and it comes back as it was if the plan sends it again. Review shows how many are set aside.
- Rehearsal results go back to Udyoga when a review session ends and when Vidya opens or comes back to the front, at most once every ten minutes, instead of after every grade.
- Sync: *Change server address* follows your sync server to another computer without signing in again; edits that clashed with another device's are kept for you to bring back; the Sync card shows changes waiting to send.

## 0.4.0 (2026-11-15)

- Interview readiness: import the study plan Udyoga (the career app) makes from your gaps, and Home shows each interview competency against its target, with a button to rehearse only your own interview stories when they are due.
- Review sessions can be limited to one deck.

## 0.3.1 (2026-11-10)

- Windows: the installer has its own id. Before, it shared one with other Brahma apps, so Windows could install it into another app's folder and replace its Start menu shortcut. Install this version to move it to its own folder; your data is not touched.

## 0.3.0 (2026-11-08)

- Learn: import a whole study plan. Copy the in-app prompt into any AI chat, paste the reply (or
  open a `.json` plan), check the summary and import. Courses arrive with due dates, topics with
  minutes, topic details and resources as one study-guide note per course, plus skills,
  flashcards linked to their course, and notes. Plans merge by title, so a second import or the
  next part of a long plan adds only what is new. Example: `docs/examples/` holds a plan for NYC
  Transit's Car Inspector exam 7612.
- "Make it with AI" writes the plan in the app, through the AI chosen for Ask AI. Type the goal
  and, if you like, the syllabus, level, weekly hours and deadline; a long plan arrives part
  after part. A chat website cannot answer in the app, so then it copies the filled-in prompt.
  Several parts pasted one after another import together, and the summary names missing parts.
- A short welcome on first start asks where your data lives: on this device only, or synced
  through a home or cloud server, with guided steps. Vidya says when a newer release is out.
- App lock: a PIN or the device's own unlock over the app.
- Ask AI for help on any screen, and Report a problem or suggest a feature from the app.
- Review pace in Settings: Light (longer gaps, fewer reviews), Standard or Intensive (shorter
  gaps before an exam). The buttons show the next gap for the pace you chose. During a review,
  "Why now?" explains in plain words why a card is due.
- Review: typed answers are graded leniently. Case, spacing, punctuation, a leading article and
  bracketed text do not matter, and any synonym listed on the back ("car / automobile") counts.
- Day streaks are hidden until switched on in Settings. Achievements are unchanged.
- Optional review reminders on Android for days with cards due, at a time and weekly limit you
  set. No server involved.
- Flashcards can carry an image and audio, and cloze cards hide `{{c1::…}}` spans.
- Export cards to a share file; import cards from CSV, tab-separated text or a Vidya file.
- The database moves to version 3 (card image and audio); existing data is kept.

## 0.2.1 (2026-10-25)

- Phones get new navigation: a floating dock that scrolls through every screen (the "More"
  sheet is gone) and a side panel listing them all with what each is for. Swipe right on any
  page, or tap the dock's menu button, to open it; Back closes it.

## 0.2.0 (2026-10-24)

- Review: flashcards in decks with spaced repetition, a due queue, a week-ahead forecast and
  retention. A daily quest to clear the queue, experience for cards and reviews, and six new
  achievements (Deep focus, Memory seeds, First recall, A hundred recalls, Still water, Long memory).
- Focus timer from Home or a course; logs the session when it ends.
- Portfolio: copy skills, work and finished courses as Markdown.
- Progress: retention and longest focus.
- Quest experience labels now use the app font.
- The database moves to version 2; existing data is kept.

## 0.1.1 (2026-10-24)

- Sync setup and pairing links (vidya://) now open and work in Vidya.

## 0.1.0 (2026-10-24)

First release.

- Programs, courses and topics with templates; study log; tests.
- Skills with levels and targets; portfolio with a strength score; tagged notes.
- Progress metrics and charts; experience, levels, streak, daily quests, 28 achievements.
- Zen light and dark theme. Encrypted local database, optional end-to-end encrypted sync.
