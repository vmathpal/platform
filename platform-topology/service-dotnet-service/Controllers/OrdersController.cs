using Microsoft.AspNetCore.Mvc;

namespace DotnetService.Controllers;

[ApiController]
[Route("api/[controller]")]
public class OrdersController : ControllerBase
{
    private readonly ILogger<OrdersController> _logger;

    public OrdersController(ILogger<OrdersController> logger)
    {
        _logger = logger;
    }

    // Sample record — deliberately has NO card number, CVV, or full
    // patient identifier fields. Payment data is represented only as an
    // opaque token issued by the payment processor (see python-service's
    // tokenize endpoint); PCI Req 3.3/3.4 forbid storing full PAN.
    public record CreateOrderRequest(string CustomerId, string PaymentToken, decimal Amount);

    [HttpPost]
    public IActionResult Create([FromBody] CreateOrderRequest request)
    {
        // Structured logging: log identifiers and amounts, never the
        // payment token itself or any field that could be PHI.
        _logger.LogInformation(
            "Order created for customer {CustomerIdHash} amount {Amount}",
            HashForLogging(request.CustomerId),
            request.Amount);

        return Accepted(new { orderId = Guid.NewGuid(), status = "pending" });
    }

    // Never log raw customer identifiers — hash them so logs remain
    // useful for correlation without becoming a PHI/PII store themselves.
    private static string HashForLogging(string value)
    {
        using var sha256 = System.Security.Cryptography.SHA256.Create();
        var bytes = sha256.ComputeHash(System.Text.Encoding.UTF8.GetBytes(value));
        return Convert.ToHexString(bytes)[..12];
    }
}
