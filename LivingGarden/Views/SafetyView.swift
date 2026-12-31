import SwiftUI

/// Warning signs: when to call your doctor, midwife or maternity unit
/// now, and when to call emergency services.
///
/// This screen never diagnoses and never reassures. It cannot tell you
/// the cause of a symptom, or whether you or your baby are well — only
/// your care team can assess that. Every statement is sourced (NHS,
/// ACOG, WHO) with a review/check date, and the content is flagged as
/// needing review by a qualified clinician before release.
struct SafetyView: View {
    @EnvironmentObject private var store: GardenStore

    private let callNowSigns: [(symbol: String, title: String, detail: String)] = [
        ("drop.fill", "Vaginal bleeding",
         "Any bleeding, light or heavy. Heavy bleeding: call emergency services."),
        ("water.waves", "Fluid leaking or a gush from the vagina",
         "This may be your waters breaking, at any stage."),
        ("hand.tap.fill", "Your baby is moving less, more weakly, or differently",
         "A change from your baby's usual pattern matters. Do not wait until the next day, and do not rely on a home heartbeat kit or app."),
        ("bolt.heart.fill", "Severe or persistent abdominal pain",
         "Pain that is strong, constant, or does not ease."),
        ("brain.head.profile", "A severe headache that will not ease",
         "Especially with vision changes or swelling."),
        ("eye.fill", "Vision changes",
         "Blurring, flashing lights, or spots."),
        ("hand.raised.fill", "Sudden swelling of your face or hands",
         "Swelling that comes on quickly."),
        ("thermometer.medium", "Fever",
         "Feeling hot, shivery, or unwell with a raised temperature."),
        ("waveform.path.ecg", "Regular contractions before 37 weeks",
         "Or contractions with bleeding, fluid loss, or reduced movements at any stage."),
        ("heart.fill", "Chest pain or difficulty breathing",
         "Call emergency services now."),
        ("figure.fall", "Fainting or a seizure",
         "Call emergency services now."),
        ("person.fill.questionmark", "Thoughts of harming yourself",
         "Call emergency services or a crisis line now, and tell someone you trust. You deserve support right away.")
    ]

    var body: some View {
        ZStack {
            VerdantBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VerdantHeader(
                        title: "Warning signs",
                        subtitle: "When to call your doctor, midwife, or maternity unit — now, not tomorrow.",
                        symbol: "cross.case.fill"
                    )

                    if store.isPaused {
                        VerdantPausedBanner()
                    }

                    urgentCard

                    GardenSectionHeader(title: "Call now if you have any of these")
                    ForEach(callNowSigns, id: \.title) { sign in
                        signCard(sign)
                    }

                    movementsCard
                    tellTeamCard
                    disclaimerCard
                    sourcesCard
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
        }
        .navigationTitle("Warning signs")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var urgentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.15))
                        .frame(width: 52, height: 52)
                    Image(systemName: "phone.fill")
                        .font(.title3)
                        .foregroundStyle(.red)
                }
                .accessibilityHidden(true)
                Text("Call your doctor, midwife, or maternity unit now")
                    .font(.headline)
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            Text("If symptoms are severe — heavy bleeding, chest pain, difficulty breathing, fainting, a seizure, or thoughts of harming yourself — call your local emergency number now.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("You do not need to be sure something is wrong before you call. Describing what you feel is enough; assessing it is your care team's job, not this app's.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.red.opacity(0.45), lineWidth: 1.5)
        )
        .accessibilityElement(children: .combine)
    }

    private func signCard(_ sign: (symbol: String, title: String, detail: String)) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(GardenColor.blossom.opacity(0.35))
                    .frame(width: 48, height: 48)
                Image(systemName: sign.symbol)
                    .foregroundStyle(GardenColor.inkMuted)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(sign.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(GardenColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(sign.detail)
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .gardenCard()
        .accessibilityElement(children: .combine)
    }

    private var movementsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "About your baby's movements")
            Text("There is no set number of movements that is right for every baby — your baby's own usual pattern is what matters. If movements slow down, weaken, stop, or change, contact your midwife or maternity unit immediately, day or night. Do not wait until the next day to see what happens, and do not use a home listening kit or an app to check the heartbeat instead of calling.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Counting movements in this app is a record for you and your care team. A count can never show that everything is well.")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GardenColor.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gardenCard()
    }

    private var tellTeamCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GardenSectionHeader(title: "What to tell your care team")
            ForEach([
                "How many weeks pregnant you are, and your due date",
                "What you are feeling, and when it started",
                "Whether your baby's movements have changed",
                "Any bleeding or fluid loss, and how much",
                "Your temperature, if you have taken it",
                "Any medicines you take, and known conditions"
            ], id: \.self) { item in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "leaf.fill")
                        .font(.caption)
                        .foregroundStyle(GardenColor.moss)
                        .padding(.top, 4)
                        .accessibilityHidden(true)
                    Text(item)
                        .font(.subheadline)
                        .foregroundStyle(GardenColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
            if let profile = store.profile {
                Text("Your due date in this app: \(profile.dueDate.formatted(date: .abbreviated, time: .omitted)) · week \(verdantCurrentWeek(dueDate: profile.dueDate))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GardenColor.inkMuted)
                    .padding(.top, 4)
            }
        }
        .gardenCard()
    }

    private var disclaimerCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(GardenColor.gold)
                .accessibilityHidden(true)
            Text("Living Garden cannot diagnose anything and cannot tell you whether you or your baby are well. If you are worried, contact your doctor, midwife, or maternity unit — even if nothing on this list matches exactly.")
                .font(.subheadline)
                .foregroundStyle(GardenColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .gardenCard()
        .accessibilityElement(children: .combine)
    }

    private var sourcesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            GardenSectionHeader(title: "Sources")
            VerdantSourceRow(
                name: "NHS — Week-by-week guide to pregnancy",
                detail: "Checked 31 Dec 2026",
                urlString: "https://www.nhs.uk/best-start-in-life/pregnancy/week-by-week-guide-to-pregnancy/"
            )
            Divider()
            VerdantSourceRow(
                name: "NHS — Your baby's movements in pregnancy",
                detail: "Reduced or changed movements: contact your midwife or maternity unit immediately. Checked 31 Dec 2026",
                urlString: "https://www.abbhealthiertogether.cymru.nhs.uk/pregnant-women/worried-you-are-unwell-during-pregnancy/your-babys-movements-pregnancy"
            )
            Divider()
            VerdantSourceRow(
                name: "ACOG — The Top 6 Pregnancy Questions I Hear From First-Time Moms",
                detail: "Movement counting guidance. Last reviewed Feb 2026",
                urlString: "https://www.acog.org/womens-health/experts-and-stories/the-latest/the-top-6-pregnancy-questions-i-hear-from-first-time-moms"
            )
            Divider()
            VerdantSourceRow(
                name: "ACOG — What's the concern about high blood pressure during pregnancy?",
                detail: "Headache, vision changes, swelling, upper-abdominal pain. Reviewed Mar 2026",
                urlString: "https://www.acog.org/womens-health/experts-and-stories/the-latest/whats-the-concern-about-high-blood-pressure-during-pregnancy-an-ob-gyn-explains"
            )
            Divider()
            VerdantSourceRow(
                name: "WHO — New guidelines on antenatal care",
                detail: "Antenatal contacts and danger-sign awareness. Published 7 Nov 2016, checked 31 Dec 2026",
                urlString: "https://www.who.int/news/item/07-11-2016-new-guidelines-on-antenatal-care-for-a-positive-pregnancy-experience"
            )
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "stethoscope")
                    .foregroundStyle(GardenColor.gold)
                    .accessibilityHidden(true)
                Text("Clinician review flag: this content needs review by a qualified clinician before release.")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GardenColor.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.top, 2)
        }
        .gardenCard()
    }
}
