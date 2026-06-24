"""
Tests for the Capture Quality Engine module.
"""

import pytest
import numpy as np
import cv2
from app.core.quality_engine import (
    detectDocument,
    checkCompleteness,
    calculateSkew,
    calculateBlur,
    analyzeCaptureQuality,
    canCapture,
    getGuidanceMessage,
    QualityThresholds,
    GuidanceType,
)


class TestDetectDocument:
    """Tests for document detection."""
    
    def test_detect_document_empty_image(self):
        """Test detection with empty image."""
        result = detectDocument(np.array([]))
        assert result["detected"] is False
        assert result["confidence"] == 0.0
        assert result["corners"] == []
    
    def test_detect_document_none_image(self):
        """Test detection with None image."""
        result = detectDocument(None)
        assert result["detected"] is False
        assert result["confidence"] == 0.0
    
    def test_detect_document_valid_image(self):
        """Test detection with valid image containing a rectangle."""
        # Create a white image with a black rectangle
        image = np.ones((400, 400, 3), dtype=np.uint8) * 255
        cv2.rectangle(image, (100, 100), (300, 300), (0, 0, 0), -1)
        
        result = detectDocument(image)
        assert isinstance(result["detected"], bool)
        assert isinstance(result["confidence"], float)
        assert 0 <= result["confidence"] <= 1
        assert isinstance(result["corners"], list)


class TestCheckCompleteness:
    """Tests for completeness checking."""
    
    def test_completeness_empty_corners(self):
        """Test completeness with empty corners."""
        result = checkCompleteness([], (400, 400))
        assert result["complete"] is False
        assert result["coverage"] == 0.0
        assert "all" in result["missing_edges"]
    
    def test_completeness_full_coverage(self):
        """Test completeness with full coverage."""
        corners = [(50, 50), (350, 50), (350, 350), (50, 350)]
        result = checkCompleteness(corners, (400, 400))
        assert isinstance(result["complete"], bool)
        assert isinstance(result["coverage"], float)
        assert isinstance(result["missing_edges"], list)
    
    def test_completeness_missing_edges(self):
        """Test completeness with edges outside frame."""
        corners = [(-10, -10), (410, -10), (410, 410), (-10, 410)]
        result = checkCompleteness(corners, (400, 400))
        assert result["complete"] is False
        assert len(result["missing_edges"]) > 0


class TestCalculateSkew:
    """Tests for skew calculation."""
    
    def test_skew_empty_corners(self):
        """Test skew with empty corners."""
        result = calculateSkew(np.zeros((100, 100, 3)), [])
        assert result["angle"] == 0.0
        assert result["is_tilted"] is False
        assert result["tilt_severity"] == "none"
    
    def test_skew_no_tilt(self):
        """Test skew with no tilt."""
        # Perfectly horizontal rectangle
        corners = [(100, 100), (300, 100), (300, 200), (100, 200)]
        result = calculateSkew(np.zeros((300, 400, 3)), corners)
        assert result["angle"] < 1.0
        assert result["is_tilted"] is False
    
    def test_skew_with_tilt(self):
        """Test skew with tilted document."""
        # Tilted rectangle
        corners = [(100, 100), (320, 130), (300, 230), (80, 200)]
        result = calculateSkew(np.zeros((300, 400, 3)), corners)
        assert isinstance(result["angle"], float)
        assert isinstance(result["is_tilted"], bool)
        assert result["tilt_severity"] in ["none", "slight", "severe"]


class TestCalculateBlur:
    """Tests for blur calculation."""
    
    def test_blur_empty_image(self):
        """Test blur with empty image."""
        result = calculateBlur(np.array([]))
        assert result["score"] == 0.0
        assert result["is_blurry"] is True
    
    def test_blur_none_image(self):
        """Test blur with None image."""
        result = calculateBlur(None)
        assert result["score"] == 0.0
        assert result["is_blurry"] is True
    
    def test_blur_sharp_image(self):
        """Test blur with sharp image."""
        # Create sharp image with high contrast edges
        image = np.random.randint(0, 256, (200, 200, 3), dtype=np.uint8)
        result = calculateBlur(image)
        assert isinstance(result["score"], float)
        assert 0 <= result["score"] <= 100
        assert isinstance(result["is_blurry"], bool)
        assert result["method"] == "laplacian"
    
    def test_blur_blurry_image(self):
        """Test blur with intentionally blurred image."""
        # Create image and blur it
        image = np.random.randint(0, 256, (200, 200, 3), dtype=np.uint8)
        blurred = cv2.GaussianBlur(image, (15, 15), 0)
        result = calculateBlur(blurred)
        assert isinstance(result["score"], float)


class TestCanCapture:
    """Tests for capture permission logic."""
    
    def test_can_capture_all_pass(self):
        """Test when all conditions pass."""
        metrics = {
            "document_detected": True,
            "is_complete": True,
            "is_blurry": False,
            "is_tilted": False,
        }
        assert canCapture(metrics) is True
    
    def test_can_capture_no_document(self):
        """Test when document not detected."""
        metrics = {
            "document_detected": False,
            "is_complete": True,
            "is_blurry": False,
            "is_tilted": False,
        }
        assert canCapture(metrics) is False
    
    def test_can_capture_incomplete(self):
        """Test when document incomplete."""
        metrics = {
            "document_detected": True,
            "is_complete": False,
            "is_blurry": False,
            "is_tilted": False,
        }
        assert canCapture(metrics) is False
    
    def test_can_capture_blurry(self):
        """Test when image is blurry."""
        metrics = {
            "document_detected": True,
            "is_complete": True,
            "is_blurry": True,
            "is_tilted": False,
        }
        assert canCapture(metrics) is False
    
    def test_can_capture_tilted(self):
        """Test when document is tilted."""
        metrics = {
            "document_detected": True,
            "is_complete": True,
            "is_blurry": False,
            "is_tilted": True,
        }
        assert canCapture(metrics) is False


class TestGetGuidanceMessage:
    """Tests for guidance message selection."""
    
    def test_guidance_no_document(self):
        """Test guidance when no document detected."""
        metrics = {"document_detected": False}
        assert getGuidanceMessage(metrics) == GuidanceType.NO_DOCUMENT.value
    
    def test_guidance_low_confidence(self):
        """Test guidance when low confidence."""
        metrics = {"document_detected": True, "detection_confidence": 0.5}
        assert getGuidanceMessage(metrics) == GuidanceType.MOVE_CLOSER.value
    
    def test_guidance_incomplete(self):
        """Test guidance when incomplete."""
        metrics = {
            "document_detected": True,
            "detection_confidence": 0.9,
            "is_complete": False,
        }
        assert getGuidanceMessage(metrics) == GuidanceType.INCOMPLETE.value
    
    def test_guidance_tilted(self):
        """Test guidance when tilted."""
        metrics = {
            "document_detected": True,
            "detection_confidence": 0.9,
            "is_complete": True,
            "is_tilted": True,
        }
        assert getGuidanceMessage(metrics) == GuidanceType.TILTED.value
    
    def test_guidance_blurry(self):
        """Test guidance when blurry."""
        metrics = {
            "document_detected": True,
            "detection_confidence": 0.9,
            "is_complete": True,
            "is_tilted": False,
            "is_blurry": True,
        }
        assert getGuidanceMessage(metrics) == GuidanceType.BLURRY.value
    
    def test_guidance_ready(self):
        """Test guidance when ready."""
        metrics = {
            "document_detected": True,
            "detection_confidence": 0.9,
            "is_complete": True,
            "is_tilted": False,
            "is_blurry": False,
        }
        assert getGuidanceMessage(metrics) == GuidanceType.READY.value


class TestAnalyzeCaptureQuality:
    """Tests for complete quality analysis."""
    
    def test_analyze_full_image(self):
        """Test complete analysis with valid image."""
        # Create test image with rectangle
        image = np.ones((400, 400, 3), dtype=np.uint8) * 255
        cv2.rectangle(image, (100, 100), (300, 300), (0, 0, 0), -1)
        
        result = analyzeCaptureQuality(image)
        
        # Check all expected keys
        expected_keys = [
            "document_detected",
            "detection_confidence",
            "corners",
            "is_complete",
            "coverage",
            "missing_edges",
            "tilt_angle",
            "is_tilted",
            "tilt_severity",
            "sharpness_score",
            "is_blurry",
            "can_capture",
            "guidance_message",
        ]
        
        for key in expected_keys:
            assert key in result, f"Missing key: {key}"
        
        assert isinstance(result["can_capture"], bool)
        assert isinstance(result["guidance_message"], str)


class TestQualityThresholds:
    """Tests for quality thresholds configuration."""
    
    def test_default_thresholds(self):
        """Test default threshold values."""
        thresholds = QualityThresholds()
        assert thresholds.min_confidence == 0.6
        assert thresholds.blur_threshold == 100.0
        assert thresholds.max_tilt_angle == 5.0
        assert thresholds.min_coverage == 0.70
        assert thresholds.frame_margin == 30
    
    def test_custom_thresholds(self):
        """Test custom threshold values."""
        thresholds = QualityThresholds(
            min_confidence=0.8,
            blur_threshold=150.0,
            max_tilt_angle=3.0,
            min_coverage=0.80,
            frame_margin=50,
        )
        assert thresholds.min_confidence == 0.8
        assert thresholds.blur_threshold == 150.0
        assert thresholds.max_tilt_angle == 3.0
        assert thresholds.min_coverage == 0.80
        assert thresholds.frame_margin == 50