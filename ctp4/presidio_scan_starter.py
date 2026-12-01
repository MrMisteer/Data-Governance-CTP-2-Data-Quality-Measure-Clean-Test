"""CTP 4 - Exercise 1b: find and redact PII hidden in free text with Presidio.

Run with: python -m ctp4.presidio_scan_starter (from the repository root)
"""
from pathlib import Path

import pandas as pd
from presidio_analyzer import AnalyzerEngine
from presidio_analyzer.nlp_engine import NlpEngineProvider
from presidio_analyzer.predefined_recognizers import PhoneRecognizer
from presidio_anonymizer import AnonymizerEngine
from presidio_anonymizer.entities import OperatorConfig

PROJECT_DIR = Path(__file__).resolve().parents[1]
DATA_PATH = PROJECT_DIR / "data" / "support_tickets.csv"
FINDINGS_PATH = PROJECT_DIR / "pii_findings.csv"
REDACTED_PATH = PROJECT_DIR / "support_tickets_redacted.csv"

# Keep the small English model so the exercise runs on a laptop.
nlp = NlpEngineProvider(
    nlp_configuration={
        "nlp_engine_name": "spacy",
        "models": [{"lang_code": "en", "model_name": "en_core_web_sm"}],
    }
).create_engine()
analyzer = AnalyzerEngine(nlp_engine=nlp, supported_languages=["en"])

print(f"Régions téléphoniques par défaut : {PhoneRecognizer().supported_regions}")
analyzer.registry.add_recognizer(
    PhoneRecognizer(supported_regions=["BE", "ES"])
)

# DATE_TIME was noisy in messages: the supplied findings include order numbers
# and phone fragments. In agent notes it detects the customer's birth date.
ENTITIES_BY_COLUMN = {
    "message": [
        "PERSON",
        "EMAIL_ADDRESS",
        "PHONE_NUMBER",
        "IBAN_CODE",
        "CREDIT_CARD",
        "LOCATION",
    ],
    "agent_notes": ["DATE_TIME"],
}

OPERATORS = {
    "PERSON": OperatorConfig("replace", {"new_value": "[NOM]"}),
    "EMAIL_ADDRESS": OperatorConfig("replace", {"new_value": "[EMAIL]"}),
    "PHONE_NUMBER": OperatorConfig("replace", {"new_value": "[TELEPHONE]"}),
    "IBAN_CODE": OperatorConfig("replace", {"new_value": "[IBAN]"}),
    "CREDIT_CARD": OperatorConfig("replace", {"new_value": "[CARTE]"}),
    "DATE_TIME": OperatorConfig("replace", {"new_value": "[DATE]"}),
    "LOCATION": OperatorConfig("replace", {"new_value": "[LIEU]"}),
}

df = pd.read_csv(DATA_PATH, dtype=str).fillna("")
anonymizer = AnonymizerEngine()
findings = []
redacted = df.copy()

for index, row in df.iterrows():
    for column, entities in ENTITIES_BY_COLUMN.items():
        text = row[column]
        if not text.strip():
            continue

        results = analyzer.analyze(
            text=text,
            language="en",
            entities=entities,
            score_threshold=0.4,
        )
        for result in results:
            findings.append(
                {
                    "ticket_id": row["ticket_id"],
                    "column": column,
                    "entity": result.entity_type,
                    "text": text[result.start : result.end],
                    "score": round(result.score, 2),
                }
            )

        if results:
            redacted.at[index, column] = anonymizer.anonymize(
                text=text,
                analyzer_results=results,
                operators=OPERATORS,
            ).text

hits = pd.DataFrame(
    findings,
    columns=["ticket_id", "column", "entity", "text", "score"],
)
hits.to_csv(FINDINGS_PATH, index=False)
redacted.to_csv(REDACTED_PATH, index=False)

if hits.empty:
    print("Aucune détection.")
else:
    print(hits.groupby(["column", "entity"]).size().to_string())

# Relecture manuelle des 20 premiers constats du fichier fourni :
# DATE_TIME : 5/20 vrais (dates de naissance dans les notes); les autres sont
# surtout des numéros de commande ou des morceaux de téléphone.
# PERSON : 17/20 vrais; les autres sont des éléments d'adresse ou des lieux.
print("Relecture du fichier fourni : DATE_TIME 5/20; PERSON 17/20.")
print(f"Constats enregistrés dans : {FINDINGS_PATH}")
print(f"Textes masqués enregistrés dans : {REDACTED_PATH}")
