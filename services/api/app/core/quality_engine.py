"""
Capture Quality Engine Module

This module provides image quality analysis for document capture.
It is completely separate from UI logic and can be used independently.

All functions accept numpy arrays (images) and return consistent result dictionaries.
"""

import cv2
import numpy as np
from typing import Dict, List, Tuple, Any
from dataclasses import dataclass
from enum import Enum
import logging

logger = logging.getLogger(__name__)


class GuidanceType(str, Enum):
    """Types of guidance messages for the user."""
    NO_DOCUMENT = "ubica el documento dentro del marco"
    MOVE_CLOSER = "acércate un poco"
    INCOMPLETE = "faltan bordes del documento"
    TILTED = "endereza el documento"
    BLURRY = "la imagen está borrosa"
    READY = "listo para capturar"


@dataclass
class QualityThresholds:
    """Configurable thresholds for quality checks."""
    # Document detection
    min_confidence: float = 0.6
    
    # Blur detection (Laplacian variance)
    blur_threshold: float = 100.0  # Lower = more blurry
    
    # Tilt detection (degrees)
    max_tilt_angle: float = 5.0
    
    # Completeness (percentage of frame covered)
    min_coverage: float = 0.70  # 70% minimum coverage
    
    # Margin for completeness check (pixels)
    frame_margin: int = 30


# Default thresholds instance
DEFAULT_THRESHOLDS = QualityThresholds()


def detectDocument(
    image: np.ndarray,
    thresholds: QualityThresholds = DEFAULT_THRESHOLDS
) -> Dict[str, Any]:
    """
    Detect if a document is present in the image.
    
    For MVP: Uses edge detection and contour analysis.
    Future: Can be replaced with ML-based document detection.
    
    Args:
        image: Input image as numpy array (BGR format)
        thresholds: Quality thresholds configuration
        
    Returns:
        Dictionary with:
        - detected: bool - whether document was detected
        - confidence: float - detection confidence (0-1)
        - corners: List[Tuple[int, int]] - document corners (4 points)
    """
    if image is None or image.size == 0:
        return {"detected": False, "confidence": 0.0, "corners": []}
    
    try:
        # Convert to grayscale
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        
        # Apply Gaussian blur to reduce noise
        blurred = cv2.GaussianBlur(gray, (5, 5), 0)
        
        # Edge detection using Canny
        edges = cv2.Canny(blurred, 50, 150)
        
        # Find contours
        contours, _ = cv2.findContours(
            edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
        )
        
        if not contours:
            return {"detected": False, "confidence": 0.0, "corners": []}
        
        # Find the largest contour (likely the document)
        largest_contour = max(contours, key=cv2.contourArea)
        
        # Calculate area ratio
        image_area = image.shape[0] * image.shape[1]
        contour_area = cv2.contourArea(largest_contour)
        area_ratio = contour_area / image_area
        
        # Approximate polygon
        peri = cv2.arcLength(largest_contour, True)
        approx = cv2.approxPolyDP(largest_contour, 0.02 * peri, True)
        
        # Check if it's a quadrilateral (4 corners)
        is_quadrilateral = len(approx) == 4
        
        # Calculate confidence based on area and shape
        if is_quadrilateral and area_ratio > 0.1:
            confidence = min(1.0, area_ratio * 2)  # Scale up for better UX
        elif area_ratio > 0.15:
            confidence = area_ratio * 1.5
        else:
            confidence = area_ratio
        
        # Extract corners
        corners = []
        if len(approx) >= 4:
            corners = [(int(point[0][0]), int(point[0][1])) for point in approx[:4]]
        else:
            # Use bounding box if not quadrilateral
            x, y, w, h = cv2.boundingRect(largest_contour)
            corners = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
        
        detected = bool(confidence >= thresholds.min_confidence)
        
        logger.debug(f"Document detection: detected={detected}, confidence={confidence:.2f}")
        
        return {
            "detected": detected,
            "confidence": round(float(confidence), 2),
            "corners": corners
        }
        
    except Exception as e:
        logger.error(f"Error in detectDocument: {e}")
        return {"detected": False, "confidence": 0.0, "corners": []}


def checkCompleteness(
    corners: List[Tuple[int, int]],
    frame_size: Tuple[int, int],
    thresholds: QualityThresholds = DEFAULT_THRESHOLDS
) -> Dict[str, Any]:
    """
    Check if the document is completely within the frame.
    
    Args:
        corners: List of 4 corner points (x, y)
        frame_size: (width, height) of the frame
        thresholds: Quality thresholds configuration
        
    Returns:
        Dictionary with:
        - complete: bool - whether document is complete
        - coverage: float - percentage of frame covered (0-1)
        - missing_edges: List[str] - which edges are missing/cut off
    """
    if not corners or len(corners) < 4:
        return {"complete": False, "coverage": 0.0, "missing_edges": ["all"]}
    
    try:
        frame_w, frame_h = frame_size
        margin = thresholds.frame_margin
        
        # Extract x and y coordinates
        xs = [p[0] for p in corners]
        ys = [p[1] for p in corners]
        
        min_x, max_x = min(xs), max(xs)
        min_y, max_y = min(ys), max(ys)
        
        # Check which edges are within margin
        missing_edges = []
        
        if min_x < margin:
            missing_edges.append("left")
        if max_x > frame_w - margin:
            missing_edges.append("right")
        if min_y < margin:
            missing_edges.append("top")
        if max_y > frame_h - margin:
            missing_edges.append("bottom")
        
        # Calculate coverage
        doc_width = max_x - min_x
        doc_height = max_y - min_y
        doc_area = doc_width * doc_height
        frame_area = frame_w * frame_h
        coverage = doc_area / frame_area if frame_area > 0 else 0
        
        # Document is complete if no edges are missing and coverage is sufficient
        complete = bool(len(missing_edges) == 0 and coverage >= thresholds.min_coverage)
        
        logger.debug(f"Completeness: complete={complete}, coverage={coverage:.2f}, missing={missing_edges}")
        
        return {
            "complete": complete,
            "coverage": round(float(coverage), 2),
            "missing_edges": missing_edges
        }
        
    except Exception as e:
        logger.error(f"Error in checkCompleteness: {e}")
        return {"complete": False, "coverage": 0.0, "missing_edges": ["error"]}


def calculateSkew(
    image: np.ndarray,
    corners: List[Tuple[int, int]],
    thresholds: QualityThresholds = DEFAULT_THRESHOLDS
) -> Dict[str, Any]:
    """
    Calculate the skew/tilt angle of the document.
    
    Args:
        image: Input image (not used in MVP, for future ML-based detection)
        corners: List of 4 corner points
        thresholds: Quality thresholds configuration
        
    Returns:
        Dictionary with:
        - angle: float - rotation angle in degrees
        - is_tilted: bool - whether document is tilted beyond threshold
        - tilt_severity: str - "none", "slight", "severe"
    """
    if not corners or len(corners) < 4:
        return {"angle": 0.0, "is_tilted": False, "tilt_severity": "none"}
    
    try:
        # Sort corners to get top-left, top-right, bottom-right, bottom-left
        # This is a simplified approach for MVP
        corners_array = np.array(corners)
        
        # Calculate angle using top edge
        top_left = corners[0]
        top_right = corners[1]
        
        dx = top_right[0] - top_left[0]
        dy = top_right[1] - top_left[1]
        
        # Calculate angle in degrees
        angle = float(abs(np.degrees(np.arctan2(dy, dx))))
        
        # Normalize angle to 0-90 range
        if angle > 90:
            angle = 180 - angle
        
        # Determine if tilted
        is_tilted = bool(angle > thresholds.max_tilt_angle)
        
        # Determine severity
        if angle < 2:
            tilt_severity = "none"
        elif angle < thresholds.max_tilt_angle:
            tilt_severity = "slight"
        else:
            tilt_severity = "severe"
        
        logger.debug(f"Skew: angle={angle:.2f}, is_tilted={is_tilted}")
        
        return {
            "angle": round(angle, 2),
            "is_tilted": is_tilted,
            "tilt_severity": tilt_severity
        }
        
    except Exception as e:
        logger.error(f"Error in calculateSkew: {e}")
        return {"angle": 0.0, "is_tilted": False, "tilt_severity": "none"}


def calculateBlur(
    image: np.ndarray,
    thresholds: QualityThresholds = DEFAULT_THRESHOLDS
) -> Dict[str, Any]:
    """
    Calculate the blur level of the image using Laplacian variance.
    
    Higher variance = sharper image
    Lower variance = blurrier image
    
    Args:
        image: Input image as numpy array
        thresholds: Quality thresholds configuration
        
    Returns:
        Dictionary with:
        - score: float - sharpness score (0-100)
        - is_blurry: bool - whether image is too blurry
        - method: str - detection method used
    """
    if image is None or image.size == 0:
        return {"score": 0.0, "is_blurry": True, "method": "laplacian"}
    
    try:
        # Convert to grayscale if needed
        if len(image.shape) == 3:
            gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        else:
            gray = image
        
        # Calculate Laplacian variance
        laplacian = cv2.Laplacian(gray, cv2.CV_64F)
        variance = float(laplacian.var())
        
        # Normalize to 0-100 score
        # Typical variance ranges: blurry < 100, sharp > 500
        score = min(100.0, (variance / 500) * 100)
        
        # Determine if blurry
        is_blurry = bool(variance < thresholds.blur_threshold)
        
        logger.debug(f"Blur: variance={variance:.2f}, score={score:.2f}, is_blurry={is_blurry}")
        
        return {
            "score": round(score, 2),
            "is_blurry": is_blurry,
            "method": "laplacian"
        }
        
    except Exception as e:
        logger.error(f"Error in calculateBlur: {e}")
        return {"score": 0.0, "is_blurry": True, "method": "laplacian"}


def analyzeCaptureQuality(
    image: np.ndarray,
    frame_size: Tuple[int, int] = None,
    thresholds: QualityThresholds = DEFAULT_THRESHOLDS
) -> Dict[str, Any]:
    """
    Perform complete capture quality analysis.
    
    This is a convenience function that runs all quality checks.
    
    Args:
        image: Input image
        frame_size: Frame size (width, height), defaults to image size
        thresholds: Quality thresholds configuration
        
    Returns:
        Dictionary with all quality metrics
    """
    if frame_size is None:
        frame_size = (image.shape[1], image.shape[0])
    
    # Run all checks
    detection_result = detectDocument(image, thresholds)
    blur_result = calculateBlur(image, thresholds)
    
    completeness_result = {"complete": False, "coverage": 0.0, "missing_edges": []}
    skew_result = {"angle": 0.0, "is_tilted": False, "tilt_severity": "none"}
    
    if detection_result["detected"] and detection_result["corners"]:
        completeness_result = checkCompleteness(
            detection_result["corners"], frame_size, thresholds
        )
        skew_result = calculateSkew(image, detection_result["corners"], thresholds)
    
    # Compile results
    quality_metrics = {
        "document_detected": detection_result["detected"],
        "detection_confidence": detection_result["confidence"],
        "corners": detection_result["corners"],
        "is_complete": completeness_result["complete"],
        "coverage": completeness_result["coverage"],
        "missing_edges": completeness_result["missing_edges"],
        "tilt_angle": skew_result["angle"],
        "is_tilted": skew_result["is_tilted"],
        "tilt_severity": skew_result["tilt_severity"],
        "sharpness_score": blur_result["score"],
        "is_blurry": blur_result["is_blurry"],
    }
    
    # Add capture readiness
    quality_metrics["can_capture"] = canCapture(quality_metrics)
    quality_metrics["guidance_message"] = getGuidanceMessage(quality_metrics)
    
    return quality_metrics


def canCapture(quality_metrics: Dict[str, Any]) -> bool:
    """
    Determine if capture should be allowed based on quality metrics.
    
    Capture is ONLY allowed when ALL conditions are true:
    - document is detected
    - document is complete (all edges inside frame)
    - image is not blurry
    - document is not severely tilted
    
    Args:
        quality_metrics: Dictionary with quality metrics
        
    Returns:
        bool: True if capture is allowed, False otherwise
    """
    conditions = [
        quality_metrics.get("document_detected", False),
        quality_metrics.get("is_complete", False),
        not quality_metrics.get("is_blurry", True),
        not quality_metrics.get("is_tilted", True),
    ]
    
    return all(conditions)


def getGuidanceMessage(quality_metrics: Dict[str, Any]) -> str:
    """
    Get the appropriate guidance message based on quality metrics.
    
    Messages are in Spanish as specified in requirements.
    
    Priority order:
    1. Document not detected
    2. Low confidence (move closer)
    3. Incomplete (edges missing)
    4. Tilted
    5. Blurry
    6. Ready
    
    Args:
        quality_metrics: Dictionary with quality metrics
        
    Returns:
        str: Guidance message in Spanish
    """
    # Priority 1: No document detected
    if not quality_metrics.get("document_detected", False):
        return GuidanceType.NO_DOCUMENT.value
    
    # Priority 2: Low confidence - move closer
    confidence = quality_metrics.get("detection_confidence", 0)
    if confidence < 0.8:
        return GuidanceType.MOVE_CLOSER.value
    
    # Priority 3: Incomplete
    if not quality_metrics.get("is_complete", False):
        return GuidanceType.INCOMPLETE.value
    
    # Priority 4: Tilted
    if quality_metrics.get("is_tilted", False):
        return GuidanceType.TILTED.value
    
    # Priority 5: Blurry
    if quality_metrics.get("is_blurry", False):
        return GuidanceType.BLURRY.value
    
    # Priority 6: Ready
    return GuidanceType.READY.value


# Export all public functions
__all__ = [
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
]