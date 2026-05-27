// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MedianOracle {
    address public admin;
    mapping(address => uint256) private _reports;

    constructor() {
        admin = msg.sender;
    }

    function report(uint256 value) external {
        _reports[msg.sender] = value;
    }

    function median() external view returns (uint256) {
        return _reports[msg.sender];
    }
}
