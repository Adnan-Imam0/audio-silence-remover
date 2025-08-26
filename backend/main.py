from fastapi import FastAPI, File, UploadFile, Form, HTTPException
from fastapi.responses import Response
from fastapi.middleware.cors import CORSMiddleware
import tempfile
import os
from pydub import AudioSegment
from pydub.silence import split_on_silence
import uuid
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Audio Silence Remover API", version="1.0.0")

# Enable CORS for mobile app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def root():
    return {
        "message": "Audio Silence Remover API is running!",
        "version": "1.0.0",
        "endpoints": {
            "process": "/process-audio",
            "docs": "/docs"
        }
    }

@app.get("/health")
async def health_check():
    return {"status": "healthy", "message": "API is working"}

@app.post("/process-audio")
async def process_audio(
    file: UploadFile = File(...),
    silence_thresh: int = Form(-50),
    min_silence_len: int = Form(1000),
    keep_silence: int = Form(200)
):
    """
    Process audio file to remove silence
    
    Parameters:
    - file: Audio file (mp3, wav, m4a, etc.)
    - silence_thresh: Silence threshold in dB (default: -50)
    - min_silence_len: Minimum silence length in ms (default: 1000)
    - keep_silence: How much silence to keep in ms (default: 200)
    """
    
    if not file.filename:
        raise HTTPException(status_code=400, detail="No file provided")
    
    # Validate file type
    allowed_extensions = ['.mp3', '.wav', '.m4a', '.aac', '.ogg', '.flac']
    file_extension = os.path.splitext(file.filename)[1].lower()
    if file_extension not in allowed_extensions:
        raise HTTPException(
            status_code=400, 
            detail=f"Unsupported file type. Allowed: {', '.join(allowed_extensions)}"
        )
    
    temp_id = str(uuid.uuid4())
    input_path = None
    output_path = None
    
    try:
        logger.info(f"Processing file: {file.filename}")
        
        # Create temporary input file
        with tempfile.NamedTemporaryFile(delete=False, suffix=file_extension) as temp_input:
            input_path = temp_input.name
            content = await file.read()
            temp_input.write(content)
        
        logger.info(f"File saved to: {input_path}")
        
        # Load audio
        audio = AudioSegment.from_file(input_path)
        original_duration = len(audio)
        logger.info(f"Original duration: {original_duration}ms")
        
        # Process audio - split on silence
        chunks = split_on_silence(
            audio,
            min_silence_len=min_silence_len,
            silence_thresh=silence_thresh,
            keep_silence=keep_silence
        )
        
        if not chunks:
            logger.warning("No audio chunks found after processing")
            raise HTTPException(status_code=400, detail="No audio content found. Try adjusting silence threshold.")
        
        # Combine chunks
        processed_audio = sum(chunks)
        processed_duration = len(processed_audio)
        
        logger.info(f"Processed duration: {processed_duration}ms")
        logger.info(f"Removed: {original_duration - processed_duration}ms ({((original_duration - processed_duration) / original_duration * 100):.1f}%)")
        
        # Export to bytes
        with tempfile.NamedTemporaryFile(delete=False, suffix='.mp3') as temp_output:
            output_path = temp_output.name
            processed_audio.export(output_path, format="mp3", bitrate="192k")
        
        # Read processed file
        with open(output_path, 'rb') as f:
            audio_data = f.read()
        
        # Return processed audio
        return Response(
            content=audio_data,
            media_type="audio/mpeg",
            headers={
                "Content-Disposition": f"attachment; filename=processed_{file.filename.split('.')[0]}.mp3",
                "X-Original-Duration": str(original_duration),
                "X-Processed-Duration": str(processed_duration),
                "X-Reduction-Percentage": f"{((original_duration - processed_duration) / original_duration * 100):.1f}"
            }
        )
        
    except Exception as e:
        logger.error(f"Error processing audio: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Error processing audio: {str(e)}")
    
    finally:
        # Cleanup temporary files
        for path in [input_path, output_path]:
            if path and os.path.exists(path):
                try:
                    os.remove(path)
                    logger.info(f"Cleaned up: {path}")
                except Exception as e:
                    logger.warning(f"Failed to cleanup {path}: {e}")

if __name__ == "__main__":
    import uvicorn
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)