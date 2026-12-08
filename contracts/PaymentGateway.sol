// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/// @title Web3 Payment Gateway
/// @notice Web3 payment gateway for merchants with invoice generation
contract PaymentGateway is ReentrancyGuard {
    IERC20 public paymentToken;

    struct Invoice { uint256 id; address merchant; address customer; uint256 amount; uint256 dueDate; bool paid; bool refunded; string metadata; }

    mapping(uint256 => Invoice) public invoices;
    mapping(address => bool) public merchants;
    mapping(address => uint256) public merchantBalances;

    uint256 public invoiceCount;
    uint256 public platformFee = 100;
    address public feeRecipient;

    event MerchantRegistered(address indexed merchant);
    event InvoiceCreated(uint256 indexed id, address merchant, address customer, uint256 amount);
    event InvoicePaid(uint256 indexed id, uint256 amount, uint256 fee);
    event InvoiceRefunded(uint256 indexed id, uint256 amount);

    constructor(address _paymentToken) {
        paymentToken = IERC20(_paymentToken);
        feeRecipient = msg.sender;
    }

    function registerMerchant() external {
        require(!merchants[msg.sender], "Already registered");
        merchants[msg.sender] = true;
        emit MerchantRegistered(msg.sender);
    }

    function createInvoice(address customer, uint256 amount, uint256 dueDate, string memory metadata) external {
        require(merchants[msg.sender], "Not a merchant");
        require(amount > 0, "Zero amount");
        invoiceCount++;
        invoices[invoiceCount] = Invoice(invoiceCount, msg.sender, customer, amount, dueDate, false, false, metadata);
        emit InvoiceCreated(invoiceCount, msg.sender, customer, amount);
    }

    function payInvoice(uint256 invoiceId) external nonReentrant {
        Invoice storage inv = invoices[invoiceId];
        require(!inv.paid, "Already paid");
        require(!inv.refunded, "Refunded");
        require(block.timestamp <= inv.dueDate || inv.dueDate == 0, "Overdue");
        uint256 fee = (inv.amount * platformFee) / 10000;
        uint256 merchantAmount = inv.amount - fee;
        paymentToken.transferFrom(msg.sender, address(this), inv.amount);
        paymentToken.transfer(feeRecipient, fee);
        paymentToken.transfer(inv.merchant, merchantAmount);
        inv.paid = true;
        merchantBalances[inv.merchant] += merchantAmount;
        emit InvoicePaid(invoiceId, inv.amount, fee);
    }

    function refundInvoice(uint256 invoiceId) external nonReentrant {
        Invoice storage inv = invoices[invoiceId];
        require(inv.merchant == msg.sender, "Not merchant");
        require(inv.paid, "Not paid");
        require(!inv.refunded, "Already refunded");
        inv.refunded = true;
        uint256 refundAmount = inv.amount - ((inv.amount * platformFee) / 10000);
        paymentToken.transferFrom(inv.merchant, inv.customer, refundAmount);
        emit InvoiceRefunded(invoiceId, refundAmount);
    }
}
