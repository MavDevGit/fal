import React, { useState, useRef, useEffect } from 'react';
import { Box, Button, TextField, IconButton, Typography, CircularProgress, Paper, Popover, InputBase, Divider, Select, MenuItem } from '@mui/material';
import { Add, Remove, CenterFocusStrong, UploadFile, AutoAwesome, ZoomIn, ZoomOut, AspectRatio, Sync, Settings, ArrowUpward, KeyboardArrowDown, Download, Delete, AutoFixHigh } from '@mui/icons-material';
import { fal } from '@fal-ai/client';
import { GoogleGenerativeAI } from '@google/generative-ai';
import 'img-comparison-slider';
const ToolOutpainting = () => {
  const [image, setImage] = useState(null);
  const [imageDims, setImageDims] = useState({ width: 0, height: 0 });
  const [boxState, setBoxState] = useState({ width: 0, height: 0, x: 0, y: 0 });
  const [prompt, setPrompt] = useState('');
  const [loading, setLoading] = useState(false);
  const [isGeneratingPrompt, setIsGeneratingPrompt] = useState(false);
  const [originalDataUrl, setOriginalDataUrl] = useState(null);
  const [resultImage, setResultImage] = useState(null);
  const [numImages, setNumImages] = useState(1);
  const [selectedModel, setSelectedModel] = useState("fal-ai/flux-pro/v1/fill");
  const [anchorEl, setAnchorEl] = useState(null);

  // Viewport transforms
  const [zoom, setZoom] = useState(1);
  const [pan, setPan] = useState({ x: 0, y: 0 });
  const [isPanning, setIsPanning] = useState(false);
  const startPanRef = useRef({ x: 0, y: 0 });
  const containerRef = useRef(null);

  // Resize handling
  const [isResizing, setIsResizing] = useState(false);
  const resizeRef = useRef({ dir: '', startX: 0, startY: 0, startBox: null });

  const handleImageUpload = (e) => {
    const file = e.target.files[0];
    if (file) {
      const reader = new FileReader();
      reader.onload = (event) => {
        const img = new Image();
        img.onload = () => {
          setImage(event.target.result);
          setImageDims({ width: img.width, height: img.height });
          setBoxState({ width: img.width, height: img.height, x: 0, y: 0 });
          setZoom(1);
          setPan({ x: 0, y: 0 });
          setResultImage(null);
        };
        img.src = event.target.result;
      };
      reader.readAsDataURL(file);
    }
  };

  // Wheel zoom
  const handleWheel = (e) => {
    e.preventDefault();
    if (e.deltaY < 0) {
      setZoom((z) => Math.min(z * 1.1, 5));
    } else {
      setZoom((z) => Math.max(z * 0.9, 0.1));
    }
  };

  useEffect(() => {
    const container = containerRef.current;
    if (container) {
      container.addEventListener('wheel', handleWheel, { passive: false });
    }
    return () => {
      if (container) container.removeEventListener('wheel', handleWheel);
    };
  }, []);

  // Panning
  const handleMouseDown = (e) => {
    if (e.button === 1 || (e.button === 0 && e.target === containerRef.current)) {
      e.preventDefault();
      setIsPanning(true);
      startPanRef.current = { x: e.clientX - pan.x, y: e.clientY - pan.y };
    }
  };

  const handleMouseMove = (e) => {
    if (isPanning) {
      setPan({
        x: e.clientX - startPanRef.current.x,
        y: e.clientY - startPanRef.current.y,
      });
    }

    if (isResizing) {
      const dx = (e.clientX - resizeRef.current.startX) / zoom;
      const dy = (e.clientY - resizeRef.current.startY) / zoom;
      const { dir, startBox } = resizeRef.current;
      let newBox = { ...startBox };

      if (dir.includes('e')) newBox.width = Math.max(100, startBox.width + dx);
      if (dir.includes('s')) newBox.height = Math.max(100, startBox.height + dy);
      if (dir.includes('w')) {
        const newWidth = Math.max(100, startBox.width - dx);
        const diff = startBox.width - newWidth;
        newBox.width = newWidth;
        newBox.x = startBox.x + diff;
      }
      if (dir.includes('n')) {
        const newHeight = Math.max(100, startBox.height - dy);
        const diff = startBox.height - newHeight;
        newBox.height = newHeight;
        newBox.y = startBox.y + diff;
      }

      setBoxState(newBox);
    }
  };

  const handleMouseUp = () => {
    setIsPanning(false);
    setIsResizing(false);
  };

  useEffect(() => {
    window.addEventListener('mousemove', handleMouseMove);
    window.addEventListener('mouseup', handleMouseUp);
    return () => {
      window.removeEventListener('mousemove', handleMouseMove);
      window.removeEventListener('mouseup', handleMouseUp);
    };
  }, [isPanning, isResizing, zoom, pan]);

  const startResize = (e, dir) => {
    e.preventDefault();
    e.stopPropagation();
    setIsResizing(true);
    resizeRef.current = {
      dir,
      startX: e.clientX,
      startY: e.clientY,
      startBox: { ...boxState },
    };
  };

  const handleGeneratePrompt = async () => {
    const geminiKey = localStorage.getItem('gemini_api_key');
    if (!geminiKey) {
      alert("Por favor, ingresa tu API Key de Gemini en la barra superior primero.");
      return;
    }
    if (!image) {
      alert("Sube una imagen primero.");
      return;
    }
    
    setIsGeneratingPrompt(true);
    setPrompt("Analizando imagen con Gemini...");
    
    try {
      const genAI = new GoogleGenerativeAI(geminiKey);
      const model = genAI.getGenerativeModel({ model: "gemini-2.5-flash" });
      
      const mimeType = image.split(';')[0].split(':')[1];
      const base64Data = image.split(',')[1];
      
      const imagePart = {
        inlineData: {
          data: base64Data,
          mimeType
        }
      };
      
      const result = await model.generateContent([
        "Describe the visual elements of this image in extreme detail. Focus on the art style, environment, lighting, character details, and textures. Return only a comma-separated descriptive prompt. Do not include introductory text.",
        imagePart
      ]);
      
      const responseText = await result.response.text();
      setPrompt(responseText.trim());
    } catch (error) {
      console.error("Gemini Error:", error);
      alert("Error al generar el prompt con Gemini: " + error.message);
      setPrompt("");
    } finally {
      setIsGeneratingPrompt(false);
    }
  };

  const handleGenerate = async () => {
    if (!image) return;
    setLoading(true);
    try {
      // Create offscreen canvas to composite the image
      const canvas = document.createElement('canvas');
      canvas.width = boxState.width;
      canvas.height = boxState.height;
      const ctx = canvas.getContext('2d');

      // Fill background with white to avoid transparent alpha channel conflicts
      ctx.fillStyle = '#FFFFFF';
      ctx.fillRect(0, 0, canvas.width, canvas.height);

      // Draw original image at correct offset (Strictly rounded to avoid 1px antialiasing halo)
      const drawX = Math.round(-boxState.x);
      const drawY = Math.round(-boxState.y);
      const imgW = Math.round(imageDims.width);
      const imgH = Math.round(imageDims.height);

      const img = new Image();
      img.src = image;
      await new Promise(r => img.onload = r);

      ctx.drawImage(img, drawX, drawY, imgW, imgH);

      // Export as PNG
      const dataUrl = canvas.toDataURL('image/png');
      
      // Save original data URL for the Before/After slider
      setOriginalDataUrl(dataUrl);

      // Create mask canvas for outpainting
      const maskCanvas = document.createElement('canvas');
      maskCanvas.width = boxState.width;
      maskCanvas.height = boxState.height;
      const maskCtx = maskCanvas.getContext('2d');
      
      // Fill entirely with WHITE (areas to regenerate/outpaint)
      maskCtx.fillStyle = '#FFFFFF';
      maskCtx.fillRect(0, 0, maskCanvas.width, maskCanvas.height);
      
      // Draw BLACK rectangle over the original image (areas to protect)
      // Using the exact same rounded coordinates guarantees 100% pixel-perfect alignment
      maskCtx.fillStyle = '#000000';
      maskCtx.fillRect(drawX, drawY, imgW, imgH);

      const maskDataUrl = maskCanvas.toDataURL('image/png');

      const basePrompt = prompt.trim() || "A seamless, continuous extension of the scene, matching the exact style, lighting, and environment perfectly.";
      const finalPrompt = `${basePrompt}, expanding the background environment seamlessly, NO text, NO letters, NO logos, NO borders, NO watermarks, NO frames, pure continuous scenery.`;

      const payload = {
        image_url: dataUrl,
        mask_url: maskDataUrl,
        prompt: finalPrompt,
        num_images: numImages,
      };

      const result = await fal.subscribe(selectedModel, {
        input: payload,
        logs: true,
        onQueueUpdate: (update) => {
          if (update.status === "IN_PROGRESS") {
            console.log(update.logs);
          }
        },
      });

      if (result.data && result.data.images && result.data.images.length > 0) {
        setResultImage(result.data.images[0].url);
      }
    } catch (error) {
      console.error('Outpainting failed:', error);
      const errMsg = error.message || (error.body && error.body.detail) || JSON.stringify(error) || "Error desconocido";
      alert('Error: ' + (typeof errMsg === 'string' ? errMsg : JSON.stringify(errMsg)));
    } finally {
      setLoading(false);
    }
  };

  const handleReset = () => {
    setBoxState({ width: imageDims.width, height: imageDims.height, x: 0, y: 0 });
    setPan({ x: 0, y: 0 });
    setZoom(1);
    setResultImage(null);
  };

  const handleClear = () => {
    setImage(null);
    setResultImage(null);
    setImageDims({ width: 0, height: 0 });
    setBoxState({ width: 0, height: 0, x: 0, y: 0 });
    setZoom(1);
    setPan({ x: 0, y: 0 });
    setPrompt('');
  };

  const handleDownload = async () => {
    if (!resultImage) return;
    try {
      const response = await fetch(resultImage);
      const blob = await response.blob();
      const localUrl = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = localUrl;
      a.download = `outpainting_${Date.now()}.png`;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      URL.revokeObjectURL(localUrl);
    } catch (e) {
      alert("Error downloading image.");
    }
  };

  const renderHandles = () => {
    const handleSize = 12;
    const handles = [
      { dir: 'nw', top: -handleSize/2, left: -handleSize/2, cursor: 'nwse-resize' },
      { dir: 'n', top: -handleSize/2, left: '50%', ml: -handleSize/2, cursor: 'ns-resize' },
      { dir: 'ne', top: -handleSize/2, right: -handleSize/2, cursor: 'nesw-resize' },
      { dir: 'e', top: '50%', mt: -handleSize/2, right: -handleSize/2, cursor: 'ew-resize' },
      { dir: 'se', bottom: -handleSize/2, right: -handleSize/2, cursor: 'nwse-resize' },
      { dir: 's', bottom: -handleSize/2, left: '50%', ml: -handleSize/2, cursor: 'ns-resize' },
      { dir: 'sw', bottom: -handleSize/2, left: -handleSize/2, cursor: 'nesw-resize' },
      { dir: 'w', top: '50%', mt: -handleSize/2, left: -handleSize/2, cursor: 'ew-resize' },
    ];

    return handles.map((h) => (
      <Box
        key={h.dir}
        onMouseDown={(e) => startResize(e, h.dir)}
        sx={{
          position: 'absolute',
          width: handleSize,
          height: handleSize,
          backgroundColor: '#fff',
          border: '2px solid #00A76F',
          borderRadius: '50%',
          cursor: h.cursor,
          top: h.top,
          left: h.left,
          right: h.right,
          bottom: h.bottom,
          marginLeft: h.ml,
          marginTop: h.mt,
          zIndex: 10,
        }}
      />
    ));
  };

  return (
    <Box sx={{ position: 'relative', width: '100%', height: 'calc(100vh - 100px)', overflow: 'hidden', bgcolor: 'background.paper', borderRadius: 2 }} ref={containerRef} onMouseDown={handleMouseDown}>
      {!image && (
        <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', height: '100%' }}>
          <Button variant="contained" component="label" startIcon={<UploadFile />} sx={{ mb: 2 }}>
            Upload Image
            <input type="file" hidden accept="image/*" onChange={handleImageUpload} />
          </Button>
          <Typography variant="body2" color="textSecondary">
            Upload an image to start outpainting
          </Typography>
        </Box>
      )}

      {image && (
        <Box
          sx={{
            position: 'absolute',
            top: '50%',
            left: '50%',
            transform: `translate(calc(-50% + ${pan.x}px), calc(-50% + ${pan.y}px)) scale(${zoom})`,
            transformOrigin: 'center center',
          }}
        >
          {resultImage ? (
            <Box sx={{ width: boxState.width, height: boxState.height, display: 'block', overflow: 'hidden', borderRadius: 2 }}>
              <img-comparison-slider 
                style={{ 
                  display: 'block', 
                  width: '100%', 
                  height: '100%',
                  '--divider-width': '6px',
                  '--divider-color': '#fff',
                  '--default-handle-width': '48px',
                  '--default-handle-shadow': '0 2px 10px rgba(0,0,0,0.4)',
                  '--default-handle-color': '#fff',
                }}
              >
                <img slot="first" src={resultImage} alt="Result" style={{ width: '100%', height: '100%', objectFit: 'fill' }} draggable="false" />
                <img slot="second" src={originalDataUrl} alt="Original" style={{ width: '100%', height: '100%', objectFit: 'fill' }} draggable="false" />
                <svg slot="handle" xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" style={{ backgroundColor: '#fff', borderRadius: '50%', boxShadow: '0 2px 10px rgba(0,0,0,0.4)', padding: '4px' }}>
                  <path d="M 20 16 L 12 24 L 20 32" fill="none" stroke="#444" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round"/>
                  <path d="M 28 16 L 36 24 L 28 32" fill="none" stroke="#444" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round"/>
                </svg>
              </img-comparison-slider>
            </Box>
          ) : (
            <Box
              sx={{
                width: boxState.width,
                height: boxState.height,
                border: '2px dashed #00A76F',
                position: 'relative',
                boxSizing: 'border-box',
                backgroundColor: 'rgba(0, 167, 111, 0.05)',
              }}
            >
              <img
                src={image}
                alt="Source"
                draggable={false}
                style={{
                  position: 'absolute',
                  top: -boxState.y,
                  left: -boxState.x,
                  width: imageDims.width,
                  height: imageDims.height,
                  opacity: 0.9,
                  pointerEvents: 'none',
                }}
              />
              {renderHandles()}
            </Box>
          )}
        </Box>
      )}

      {image && (
        <Paper sx={{ position: 'absolute', right: 24, top: 24, p: 1, display: 'flex', flexDirection: 'column', gap: 1, zIndex: 20 }}>
          <IconButton size="small" onClick={() => setZoom(z => Math.min(z + 0.1, 5))}><Add fontSize="small" /></IconButton>
          <Typography variant="caption" align="center">{Math.round(zoom * 100)}%</Typography>
          <IconButton size="small" onClick={() => setZoom(z => Math.max(z - 0.1, 0.1))}><Remove fontSize="small" /></IconButton>
          <IconButton size="small" onClick={() => { setZoom(1); setPan({x:0, y:0}); }}><CenterFocusStrong fontSize="small" /></IconButton>
          
          <Divider sx={{ my: 0.5 }} />
          <IconButton size="small" onClick={handleClear} sx={{ color: 'error.main', '&:hover': { bgcolor: 'rgba(211,47,47,0.1)' } }}>
            <Delete fontSize="small" />
          </IconButton>

          {resultImage && (
            <>
              <Divider sx={{ my: 0.5 }} />
              <IconButton size="small" onClick={handleDownload} sx={{ color: 'primary.main', bgcolor: 'rgba(0,167,111,0.1)', '&:hover': { bgcolor: 'rgba(0,167,111,0.2)' } }}>
                <Download fontSize="small" />
              </IconButton>
            </>
          )}
        </Paper>
      )}

      {image && (
        <>
          <Paper
            elevation={8}
            sx={{
              position: 'absolute',
              bottom: 32,
              left: '50%',
              transform: 'translateX(-50%)',
              p: '12px 16px',
              display: 'flex',
              flexDirection: 'column',
              gap: 1.5,
              borderRadius: '32px',
              width: '90%',
              maxWidth: 700,
              zIndex: 20,
              bgcolor: 'background.paper',
              border: '1px solid',
              borderColor: 'divider',
            }}
          >
            <InputBase
              fullWidth
              placeholder="Expand your image and describe what you want to change (optional)"
              value={prompt}
              onChange={(e) => setPrompt(e.target.value)}
              disabled={isGeneratingPrompt}
              sx={{ fontSize: '0.95rem', color: 'text.primary', px: 1 }}
              endAdornment={
                <IconButton 
                  size="small" 
                  onClick={handleGeneratePrompt} 
                  disabled={isGeneratingPrompt || !image}
                  sx={{ color: '#8b5cf6', '&:hover': { bgcolor: 'rgba(139, 92, 246, 0.1)' }, ml: 1 }}
                  title="Auto-Prompt con Gemini"
                >
                  {isGeneratingPrompt ? <CircularProgress size={20} color="inherit" /> : <AutoFixHigh fontSize="small" />}
                </IconButton>
              }
            />
            <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', px: 1 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <Box sx={{ display: 'flex', gap: 1 }}>
                  <Box sx={{ display: 'flex', alignItems: 'center', px: 1.5, py: 0.5, borderRadius: '24px', border: '1px solid', borderColor: 'divider' }}>
                    <Typography variant="caption" sx={{ mr: 1, color: 'text.secondary' }}>↔</Typography>
                    <Typography variant="caption" sx={{ color: 'text.primary', fontWeight: 'medium' }}>{Math.round(boxState.width)} px</Typography>
                  </Box>
                  <Box sx={{ display: 'flex', alignItems: 'center', px: 1.5, py: 0.5, borderRadius: '24px', border: '1px solid', borderColor: 'divider' }}>
                    <Typography variant="caption" sx={{ mr: 1, color: 'text.secondary' }}>↕</Typography>
                    <Typography variant="caption" sx={{ color: 'text.primary', fontWeight: 'medium' }}>{Math.round(boxState.height)} px</Typography>
                  </Box>
                </Box>
                <IconButton size="small" onClick={handleReset} sx={{ ml: 1, color: 'text.secondary' }}><Sync fontSize="small" /></IconButton>
              </Box>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
                <Button 
                  size="small" 
                  startIcon={<Settings fontSize="small" />} 
                  endIcon={<KeyboardArrowDown fontSize="small" />}
                  color="inherit" 
                  onClick={(e) => setAnchorEl(e.currentTarget)}
                  sx={{ textTransform: 'none', bgcolor: 'action.hover', borderRadius: '24px', px: 2, py: 0.75, '&:hover': { bgcolor: 'action.selected' } }}
                >
                  {selectedModel === "fal-ai/flux-pro/kontext/max" ? "Max" : 
                   selectedModel === "fal-ai/flux-pro/kontext" ? "Standard" : "Fill"}
                </Button>
                <IconButton 
                  onClick={handleGenerate} 
                  disabled={loading}
                  sx={{ 
                    bgcolor: 'text.primary', 
                    color: 'background.paper', 
                    width: 40,
                    height: 40,
                    borderRadius: '50%',
                    '&:hover': { bgcolor: 'text.secondary' },
                    '&.Mui-disabled': { bgcolor: 'action.disabledBackground', color: 'action.disabled' }
                  }}
                >
                  {loading ? <CircularProgress size={20} color="inherit" /> : <ArrowUpward fontSize="small" />}
                </IconButton>
              </Box>
            </Box>
          </Paper>

          <Popover
            open={Boolean(anchorEl)}
            anchorEl={anchorEl}
            onClose={() => setAnchorEl(null)}
            anchorOrigin={{ vertical: 'top', horizontal: 'right' }}
            transformOrigin={{ vertical: 'bottom', horizontal: 'right' }}
            sx={{ mt: -1 }}
            PaperProps={{ 
              sx: { 
                borderRadius: '24px', 
                minWidth: 220, 
                bgcolor: '#ffffff', 
                border: 'none', 
                boxShadow: '0 10px 40px -10px rgba(0,0,0,0.15)',
                backgroundImage: 'none'
              } 
            }}
          >
            <Box sx={{ p: '16px 20px' }}>
              <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 2 }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
                  <Settings fontSize="small" sx={{ color: '#6b7280' }} />
                  <Typography sx={{ color: '#4b5563', fontSize: '0.9rem' }}>Model</Typography>
                </Box>
                <Box sx={{ display: 'flex', alignItems: 'center' }}>
                  <Select
                    value={selectedModel}
                    onChange={(e) => setSelectedModel(e.target.value)}
                    variant="standard"
                    disableUnderline
                    IconComponent={KeyboardArrowDown}
                    sx={{ 
                      color: '#374151', 
                      fontSize: '0.9rem', 
                      fontWeight: 500,
                      '& .MuiSelect-select': { py: 0, pr: '24px !important' },
                      '& .MuiSvgIcon-root': { color: '#6b7280', right: 0, position: 'absolute', pointerEvents: 'none' }
                    }}
                  >
                    <MenuItem value="fal-ai/flux-pro/kontext/max" sx={{ fontSize: '0.9rem' }}>Kontext Max</MenuItem>
                    <MenuItem value="fal-ai/flux-pro/kontext" sx={{ fontSize: '0.9rem' }}>Kontext Std</MenuItem>
                    <MenuItem value="fal-ai/flux-pro/v1/fill" sx={{ fontSize: '0.9rem', fontWeight: 'bold' }}>Fill (Outpaint)</MenuItem>
                  </Select>
                </Box>
              </Box>
              <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
                  <AutoAwesome fontSize="small" sx={{ color: '#6b7280' }} />
                  <Typography sx={{ color: '#4b5563', fontSize: '0.9rem' }}>Images</Typography>
                </Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
                  <IconButton 
                    size="small"
                    onClick={() => setNumImages(Math.max(1, numImages - 1))} 
                    sx={{ bgcolor: '#f3f4f6', width: 32, height: 32, '&:hover': { bgcolor: '#e5e7eb' } }}
                  >
                    <Remove fontSize="small" sx={{ color: '#6b7280' }} />
                  </IconButton>
                  <Typography sx={{ minWidth: 20, textAlign: 'center', color: '#111827', fontSize: '0.95rem', fontWeight: 600 }}>
                    {numImages}
                  </Typography>
                  <IconButton 
                    size="small"
                    onClick={() => setNumImages(Math.min(4, numImages + 1))} 
                    sx={{ bgcolor: '#f3f4f6', width: 32, height: 32, '&:hover': { bgcolor: '#e5e7eb' } }}
                  >
                    <Add fontSize="small" sx={{ color: '#6b7280' }} />
                  </IconButton>
                </Box>
              </Box>
            </Box>
          </Popover>
        </>
      )}
    </Box>
  );
};

export default ToolOutpainting;
