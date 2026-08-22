package com.cloudnow.sample;

import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.bind.annotation.*;

/**
 * Sample healthcare-claims-adjacent endpoint. Demonstrates the HIPAA
 * pattern this solution follows: any field that could be PHI (patient
 * name, diagnosis code, date of birth) is never written to application
 * logs — only a one-way hash of the patient identifier is logged, purely
 * for correlation, and the audit trail of *who accessed what* lives in
 * AKS/Key Vault/Storage diagnostic logs (see infra/modules/monitoring),
 * not in this service's own log stream.
 */
@RestController
@RequestMapping("/api/claims")
public class ClaimsController {

    private static final Logger log = LoggerFactory.getLogger(ClaimsController.class);

    public record ClaimSubmission(String patientId, String claimType, double amount) {}

    @PostMapping
    public ClaimResponse submit(@RequestBody ClaimSubmission submission) {
        log.info("claim_submitted patient={} type={} amount={}",
                hashForLogging(submission.patientId()),
                submission.claimType(),
                submission.amount());

        // Real implementation persists to a data store with encryption
        // at rest (CMK) and field-level access control — omitted here.
        return new ClaimResponse(java.util.UUID.randomUUID().toString(), "received");
    }

    public record ClaimResponse(String claimId, String status) {}

    private static String hashForLogging(String value) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(value.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash).substring(0, 12);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
