// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MedianOracle
/// @notice Collects bounded integer reports from a fixed reporter set and exposes their median.
/// @dev The contract keeps a storage mapping plus a compact reporter list so removals stay O(1).
interface IMedianOracle {
    /// @notice Submit a new value for the caller.
    function report(uint256 value) external;

    /// @notice Return the median of all current reports.
    function median() external view returns (uint256);
}

/// @notice Small median helper that sorts a memory array in place.
library MedianMath {
    error EmptyValues();

    /// @notice Sort values ascending using insertion sort.
    /// @dev Reporter count is capped, so the quadratic worst case stays bounded.
    function sort(uint256[] memory values) internal pure returns (uint256[] memory) {
        uint256 length = values.length;
        for (uint256 i = 1; i < length; i++) {
            uint256 key = values[i];
            uint256 j = i;
            while (j > 0 && values[j - 1] > key) {
                values[j] = values[j - 1];
                j--;
            }
            values[j] = key;
        }
        return values;
    }

    /// @notice Return the median for a non-empty list.
    function median(uint256[] memory values) internal pure returns (uint256) {
        if (values.length == 0) {
            revert EmptyValues();
        }
        uint256[] memory sorted = sort(values);
        uint256 middle = sorted.length / 2;
        if (sorted.length % 2 == 1) {
            return sorted[middle];
        }
        uint256 lower = sorted[middle - 1];
        uint256 upper = sorted[middle];
        return lower + (upper - lower) / 2;
    }
}

/// @notice Median oracle with admin-controlled bounds and a capped reporter set.
contract MedianOracle is IMedianOracle {
    /// @notice Maximum number of reporters accepted by the contract.
    uint256 public constant MAX_REPORTERS = 64;

    /// @notice Admin allowed to update bounds, pause reporting, and remove reporters.
    address public admin;

    /// @notice Lowest accepted report value.
    uint256 public minValue;

    /// @notice Highest accepted report value.
    uint256 public maxValue;

    /// @notice When true, new reports are rejected.
    bool public paused;

    mapping(address => uint256) private _reports;
    mapping(address => bool) private _hasReport;
    mapping(address => uint256) private _reporterIndex;
    address[] private _reporters;

    /// @notice Emitted when a reporter submits a value.
    event Reported(address indexed reporter, uint256 value, uint256 timestamp);

    /// @notice Emitted when the accepted value range changes.
    event BoundsUpdated(uint256 minValue, uint256 maxValue);

    /// @notice Emitted when an admin removes a reporter.
    event ReporterRemoved(address indexed reporter);

    /// @notice Emitted when reporting is paused or resumed.
    event PauseChanged(bool paused);

    /// @notice Emitted when admin control moves to a new address.
    event AdminTransferred(address indexed previousAdmin, address indexed newAdmin);

    error NotAdmin();
    error InvalidBounds();
    error ValueOutOfBounds();
    error OraclePaused();
    error TooManyReporters();
    error NoReports();
    error ZeroAddress();
    error ReporterNotFound();

    modifier onlyAdmin() {
        if (msg.sender != admin) {
            revert NotAdmin();
        }
        _;
    }

    /// @param initialMin Lowest accepted value.
    /// @param initialMax Highest accepted value.
    constructor(uint256 initialMin, uint256 initialMax) {
        if (initialMin > initialMax) {
            revert InvalidBounds();
        }
        admin = msg.sender;
        minValue = initialMin;
        maxValue = initialMax;
        emit BoundsUpdated(initialMin, initialMax);
        emit AdminTransferred(address(0), msg.sender);
    }

    /// @inheritdoc IMedianOracle
    function report(uint256 value) external override {
        if (paused) {
            revert OraclePaused();
        }
        _writeReport(msg.sender, value);
    }

    /// @inheritdoc IMedianOracle
    function median() external view override returns (uint256) {
        uint256 count = _reporters.length;
        if (count == 0) {
            revert NoReports();
        }
        uint256[] memory values = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            values[i] = _reports[_reporters[i]];
        }
        return MedianMath.median(values);
    }

    /// @notice Read a single reporter value.
    /// @return value Stored value, or zero when absent.
    /// @return present True when the reporter has an active report.
    function getReport(address reporter) external view returns (uint256 value, bool present) {
        return (_reports[reporter], _hasReport[reporter]);
    }

    /// @notice Return all active reporters and their values.
    function allReports() external view returns (address[] memory accounts, uint256[] memory values) {
        uint256 count = _reporters.length;
        accounts = new address[](count);
        values = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            address reporter = _reporters[i];
            accounts[i] = reporter;
            values[i] = _reports[reporter];
        }
    }

    /// @notice Return the number of active reporters.
    function reporterCount() external view returns (uint256) {
        return _reporters.length;
    }

    /// @notice Admin helper to set several reports in one transaction.
    /// @param accounts Reporter addresses to update.
    /// @param values Values to assign to each reporter.
    function batchReport(address[] calldata accounts, uint256[] calldata values) external onlyAdmin {
        if (accounts.length != values.length) {
            revert InvalidBounds();
        }
        for (uint256 i = 0; i < accounts.length; i++) {
            if (accounts[i] == address(0)) {
                revert ZeroAddress();
            }
            _writeReport(accounts[i], values[i]);
        }
    }

    /// @notice Update the accepted value range.
    function setBounds(uint256 newMin, uint256 newMax) external onlyAdmin {
        if (newMin > newMax) {
            revert InvalidBounds();
        }
        minValue = newMin;
        maxValue = newMax;
        emit BoundsUpdated(newMin, newMax);
    }

    /// @notice Pause or resume new reports.
    function setPaused(bool status) external onlyAdmin {
        paused = status;
        emit PauseChanged(status);
    }

    /// @notice Remove a reporter and delete its stored value.
    function removeReporter(address reporter) external onlyAdmin {
        uint256 index = _reporterIndex[reporter];
        if (index == 0) {
            revert ReporterNotFound();
        }
        uint256 lastIndex = _reporters.length;
        if (index != lastIndex) {
            address moved = _reporters[lastIndex - 1];
            _reporters[index - 1] = moved;
            _reporterIndex[moved] = index;
        }
        _reporters.pop();
        delete _reporterIndex[reporter];
        delete _reports[reporter];
        delete _hasReport[reporter];
        emit ReporterRemoved(reporter);
    }

    /// @notice Move admin control to a new address.
    function transferAdmin(address newAdmin) external onlyAdmin {
        if (newAdmin == address(0)) {
            revert ZeroAddress();
        }
        emit AdminTransferred(admin, newAdmin);
        admin = newAdmin;
    }

    function _writeReport(address reporter, uint256 value) private {
        if (value < minValue || value > maxValue) {
            revert ValueOutOfBounds();
        }
        if (!_hasReport[reporter]) {
            if (_reporters.length >= MAX_REPORTERS) {
                revert TooManyReporters();
            }
            _reporters.push(reporter);
            _reporterIndex[reporter] = _reporters.length;
        }
        _reports[reporter] = value;
        _hasReport[reporter] = true;
        emit Reported(reporter, value, block.timestamp);
    }
}
