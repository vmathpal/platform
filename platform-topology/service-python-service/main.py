"""
Payment-adjacent sample service.

Demonstrates the PCI DSS pattern this whole solution follows: the raw
Primary Account Number (PAN) is NEVER received, stored, or logged by our
services. In a real deployment this service sits behind a PCI-validated
payment processor's client-side tokenization (Stripe.js, Braintree, etc.)
so the PAN never even reaches our network boundary — this endpoint only
ever sees an opaque token.
"""
import hashlib
import logging
import os

from fastapi import FastAPI
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("python-service")

app = FastAPI(title="python-service")


class TokenizeConfirmRequest(BaseModel):
    # payment_token is issued by the external PCI-validated processor.
    # This service persists/relays the token only — never raw card data.
    payment_token: str = Field(..., min_length=8)
    customer_id: str
    amount_cents: int


def hash_for_logging(value: str) -> str:
    """Hash any customer identifier before it touches a log line."""
    return hashlib.sha256(value.encode("utf-8")).hexdigest()[:12]


@app.get("/healthz")
def health():
    return {"status": "ok"}


@app.post("/payments/confirm")
def confirm_payment(request: TokenizeConfirmRequest):
    # Structured, PAN-free logging only.
    logger.info(
        "payment_confirmed customer=%s amount_cents=%s",
        hash_for_logging(request.customer_id),
        request.amount_cents,
    )

    # NEVER do this: logger.info(f"card {raw_pan} charged")
    # The absence of any field named card_number / cvv / pan in
    # TokenizeConfirmRequest is deliberate, not an oversight.

    return {"status": "confirmed", "reference": request.payment_token[:8] + "…"}


@app.get("/config-check")
def config_check():
    # Secrets are read from environment variables that are themselves
    # populated at pod-start time from Key Vault via the Secrets Store
    # CSI driver + workload identity — never baked into the image or
    # committed to source control.
    has_downstream_key = bool(os.environ.get("DOWNSTREAM_API_KEY"))
    return {"downstream_secret_loaded": has_downstream_key}
