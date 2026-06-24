"""
Core module for the Smart Capture Platform API.
"""

from .quality_engine import (
    detectDocument,
    checkCompleteness,
    calculateSkew,
    calculateBlur,
    analyzeCaptureQuality,
    canCapture,
    getGuidanceMessage,
    QualityThresholds,
    DEFAULT_THRESHOLDS,
    GuidanceType,
)
from .config import settings
from .logging import setup_logging

__all__ = [
    # Quality Engine
    "detectDocument",
    "checkCompleteness",
    "calculateSkew",
    "calculateBlur",
    "analyzeCaptureQuality",
    "canCapture",
    "getGuidanceMessage",
    "QualityThresholds",
    "DEFAULT_THRESHOLDS",
    "GuidanceType",
    # Config
    "settings",
    # Logging
    "setup_logging",
]