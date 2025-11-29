// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title AetherLink
 * @author You (or Grok-assisted)
 * @notice A decentralized messaging and value transfer bridge between real-world identities and on-chain souls.
 *         "Linking the Aether – where intent becomes immutable."
 */
contract AetherLink {
    // ============ Events ============
    event MessageSent(
        address indexed sender,
        address indexed recipient,
        string content,
        uint256 timestamp,
        uint256 messageId
    );

    event LinkForged(
        address indexed user,
        string identityHash, // e.g., keccak256 of off-chain identity proof
        uint256 timestamp
    );

    event ValueTransferred(
        address indexed from,
        address indexed to,
        uint256 amount,
        uint256 messageId
    );

    // ============ Storage ============
    uint256 public totalMessages;
    
    struct Message {
        address sender;
        address recipient;
        string content;
        uint256 timestamp;
        uint256 value; // ETH sent with the message
    }

    // messageId => Message
    mapping(uint256 => Message) public messages;

    // user => their on-chain "soul" identity hash
    mapping(address => string) public soulPrint;

    // ============ Core Functions ============

    /**
     * @dev Forge your on-chain soul by binding an off-chain identity proof
     */
    function forgeSoul(string calldata identityHash) external {
        require(bytes(soulPrint[msg.sender]).length == 0, "Soul already forged");
        soulPrint[msg.sender] = identityHash;
        emit LinkForged(msg.sender, identityHash, block.timestamp);
    }

    /**
     * @dev Send an encrypted or plain message + optional ETH to anyone
     */
    function sendMessage(address recipient, string calldata content) external payable returns (uint256 messageId) {
        require(msg.sender != recipient, "Cannot send to self");
        require(bytes(soulPrint[msg.sender]).length > 0, "Forge your soul first");

        messageId = totalMessages++;
        messages[messageId] = Message({
            sender: msg.sender,
            recipient: recipient,
            content: content,
            timestamp: block.timestamp,
            value: msg.value
        });

        emit MessageSent(msg.sender, recipient, content, block.timestamp, messageId);

        if (msg.value > 0) {
            emit ValueTransferred(msg.sender, recipient, msg.value, messageId);
        }

        // If recipient has forged their soul, they can later claim the ETH
        if (msg.value > 0 && bytes(soulPrint[recipient]).length > 0) {
            payable(recipient).transfer(msg.value);
        }
    }

    /**
     * @dev Claim pending ETH from messages sent to you before you forged your soul
     */
    function claimPendingValue() external {
        require(bytes(soulPrint[msg.sender]).length > 0, "Forge your soul first");

        uint256 pending = 0;
        for (uint256 i = 0; i < totalMessages; i++) {
            Message memory msg_ = messages[i];
            if (msg_.recipient == msg.sender && msg_.value > 0) {
                // Simple prevention of double-claiming
                if (msg_.value == messages[i].value) {
                    pending += msg_.value;
                    messages[i].value = 0; // mark as claimed
                    emit ValueTransferred(msg_.sender, msg.sender, msg_.value, i);
                }
            }
        }

        require(pending > 0, "No pending value");
        payable(msg.sender).transfer(pending);
    }

    // ============ View Functions ============
    function getMessage(uint256 messageId) external view returns (Message memory) {
        return messages[messageId];
    }
}
