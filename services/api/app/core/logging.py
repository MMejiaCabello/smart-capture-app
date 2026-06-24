"""
Logging configuration for the Smart Capture Platform API.
"""

import logging
import sys
from app.core.config import settings


def setup_logging():
    """
    Setup application logging with consistent formatting.
    """
    # Configure root logger
    logging.basicConfig(
        level=getattr(logging, settings.LOG_LEVEL.upper()),
        format=settings.LOG_FORMAT,
        handlers=[
            logging.StreamHandler(sys.stdout),
        ],
    )
    
    # Set levels for specific loggers
    logging.getLogger("uvicorn").setLevel(logging.INFO)
    logging.getLogger("fastapi").setLevel(logging.INFO)
    
    # Create app logger
    logger = logging.getLogger("smart_capture")
    logger.setLevel(getattr(logging, settings.LOG_LEVEL.upper()))
    
    return logger