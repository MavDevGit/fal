import React, { useState, useRef } from 'react';
import { Box, Typography, Button, Grid, Card, CardMedia, CardContent, CardActions, Select, MenuItem, Switch, FormControlLabel, CircularProgress, IconButton, Slider, FormControl, InputLabel, Divider, Stack, Tooltip } from '@mui/material';
import { CloudUpload, Download, Close, InfoOutlined } from '@mui/icons-material';
import { fal } from '@fal-ai/client';
import JSZip from 'jszip';

function fileToDataUrl(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = reject;
    reader.readAsDataURL(file);
  });
}

function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = "anonymous";
    img.onload = () => resolve(img);
    img.onerror = reject;
    if (src instanceof File) {
      img.src = URL.createObjectURL(src);
    } else {
      img.src = src;
    }
  });
}

async function preserveAlpha(originalFile, upscaledImgUrl) {
  const [origImg, upscaledImg] = await Promise.all([
    loadImage(originalFile),
    loadImage(upscaledImgUrl)
  ]);
  
  const width = upscaledImg.width;
  const height = upscaledImg.height;

  const canvas = document.createElement("canvas");
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext("2d", { willReadFrequently: true });
  
  ctx.drawImage(upscaledImg, 0, 0, width, height);
  const upscaledData = ctx.getImageData(0, 0, width, height);

  const alphaCanvas = document.createElement("canvas");
  alphaCanvas.width = width;
  alphaCanvas.height = height;
  const alphaCtx = alphaCanvas.getContext("2d", { willReadFrequently: true });
  
  alphaCtx.drawImage(origImg, 0, 0, width, height);
  const alphaData = alphaCtx.getImageData(0, 0, width, height);

  for (let i = 0; i < upscaledData.data.length; i += 4) {
    upscaledData.data[i + 3] = alphaData.data[i + 3];
  }

  ctx.putImageData(upscaledData, 0, 0);
  return canvas.toDataURL("image/png");
}

export default function ToolUpscaler() {
  const [files, setFiles] = useState([]);
  const [globalPreserveAlpha, setGlobalPreserveAlpha] = useState(true);
  const [upscaleMode, setUpscaleMode] = useState('factor');
  const [globalFactor, setGlobalFactor] = useState(2);
  const [targetResolution, setTargetResolution] = useState('1080p');
  const [noiseScale, setNoiseScale] = useState(0.1);
  const [outputFormat, setOutputFormat] = useState('png');
  const [isProcessing, setIsProcessing] = useState(false);
  const [isZipping, setIsZipping] = useState(false);
  const fileInputRef = useRef(null);

  const handleFileSelect = async (event) => {
    const selectedFiles = Array.from(event.target.files).filter(f => f.type.startsWith('image/'));
    
    // Add image dimensions
    const fileData = await Promise.all(selectedFiles.map(async (file) => {
      const img = await loadImage(file);
      return {
        file,
        previewUrl: URL.createObjectURL(file),
        origW: img.width,
        origH: img.height,
        factor: 2,
        status: 'idle', // idle, loading, done, error
        resultUrl: null,
        statusMsg: ''
      };
    }));

    setFiles(prev => [...prev, ...fileData]);
    event.target.value = null; // reset
  };


  const updateFileStatus = (index, status, msg = '', url = null) => {
    setFiles(prev => {
      const newFiles = [...prev];
      newFiles[index].status = status;
      newFiles[index].statusMsg = msg;
      if (url) newFiles[index].resultUrl = url;
      return newFiles;
    });
  };

  const removeFile = (indexToRemove) => {
    setFiles(prev => prev.filter((_, i) => i !== indexToRemove));
  };

  const processImage = async (item, index) => {
    updateFileStatus(index, 'loading', 'Preparando...');
    
    try {
      const dataUrl = await fileToDataUrl(item.file);
      updateFileStatus(index, 'loading', 'Iniciando Upscale...');

      const inputParams = {
        image_url: dataUrl,
        upscale_mode: upscaleMode,
        noise_scale: noiseScale,
        output_format: outputFormat
      };

      if (upscaleMode === 'factor') {
        inputParams.upscale_factor = globalFactor;
      } else {
        inputParams.target_resolution = targetResolution;
      }

      const result = await fal.subscribe("fal-ai/seedvr/upscale/image", {
        input: inputParams,
        logs: true,
        onQueueUpdate: (update) => {
          if (update.status === "IN_PROGRESS") updateFileStatus(index, 'loading', 'Procesando SeedVR2...');
          if (update.status === "COMPLETED") updateFileStatus(index, 'loading', 'Descargando...');
        }
      });

      let finalUrl = result.data.image.url;
      if (globalPreserveAlpha && item.file.name.toLowerCase().endsWith(".png")) {
        updateFileStatus(index, 'loading', 'Restaurando Transparencia...');
        finalUrl = await preserveAlpha(item.file, finalUrl);
      }

      updateFileStatus(index, 'done', 'Completado', finalUrl);
    } catch (error) {
      console.error("Upscale Error:", error);
      const errMsg = error.message || (error.body && error.body.detail) || "Error desconocido";
      updateFileStatus(index, 'error', `Error: ${errMsg}`);
    }
  };

  const handleStartBatch = async () => {
    if (files.length === 0) return;
    setIsProcessing(true);
    await Promise.all(files.filter(f => f.status !== 'done').map((f, i) => processImage(f, i)));
    setIsProcessing(false);
  };

  const handleDownload = async (item) => {
    try {
      const response = await fetch(item.resultUrl);
      const blob = await response.blob();
      const localUrl = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = localUrl;
      
      const originalNameWithoutExt = item.file.name.substring(0, item.file.name.lastIndexOf('.')) || item.file.name;
      const downloadExt = (outputFormat === 'jpeg') ? 'jpg' : outputFormat;
      a.download = `upscaled_${originalNameWithoutExt}.${downloadExt}`;
      
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      URL.revokeObjectURL(localUrl);
    } catch (e) {
      alert("Error al descargar la imagen.");
    }
  };

  const handleDownloadAll = async () => {
    const completedFiles = files.filter(f => f.status === 'done' && f.resultUrl);
    if (completedFiles.length === 0) return;

    setIsZipping(true);
    try {
      const zip = new JSZip();
      
      await Promise.all(completedFiles.map(async (item, idx) => {
        const response = await fetch(item.resultUrl);
        const blob = await response.blob();
        
        const originalNameWithoutExt = item.file.name.substring(0, item.file.name.lastIndexOf('.')) || item.file.name;
        const downloadExt = (outputFormat === 'jpeg') ? 'jpg' : outputFormat;
        const filename = `upscaled_${originalNameWithoutExt}_${idx + 1}.${downloadExt}`;
        
        zip.file(filename, blob);
      }));

      const content = await zip.generateAsync({ type: 'blob' });
      const localUrl = URL.createObjectURL(content);
      const a = document.createElement('a');
      a.href = localUrl;
      a.download = `upscaled_batch_${Date.now()}.zip`;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      URL.revokeObjectURL(localUrl);
    } catch (e) {
      console.error("Zip error:", e);
      alert("Error al generar el archivo ZIP.");
    } finally {
      setIsZipping(false);
    }
  };

  return (
    <Box>
      <Box sx={{ border: 1, borderStyle: 'dashed', borderColor: 'divider', borderRadius: 2, p: 4, textAlign: 'center', mb: 3, bgcolor: 'background.paper', cursor: 'pointer', '&:hover': { opacity: 0.72 } }} onClick={() => fileInputRef.current?.click()}>
        <CloudUpload sx={{ fontSize: 48, color: 'primary.main', mb: 1 }} />
        <Typography variant="h6">Haz clic para añadir imágenes</Typography>
        <Typography variant="body2" color="text.secondary">Soporta JPG, PNG, WebP</Typography>
        <input type="file" multiple hidden ref={fileInputRef} onChange={handleFileSelect} accept="image/*" />
      </Box>      <Card sx={{ mb: 3, overflow: 'hidden' }}>
        <Box sx={{ p: 2, borderBottom: 1, borderColor: 'divider', bgcolor: 'background.default' }}>
          <Typography variant="subtitle1" fontWeight="bold">Opciones de SeedVR2</Typography>
        </Box>
        <Box sx={{ p: 3 }}>
          <Grid container spacing={4}>
            {/* Escalado */}
            <Grid item xs={12} md={6}>
              <Typography variant="overline" color="text.secondary" sx={{ display: 'block', mb: 2 }}>
                Modo de Escalado
              </Typography>
              <Stack spacing={3}>
                <FormControl fullWidth size="small">
                  <InputLabel>Modo de Escalado</InputLabel>
                  <Select value={upscaleMode} label="Modo de Escalado" onChange={(e) => setUpscaleMode(e.target.value)}>
                    <MenuItem value="factor">Por Factor (Multiplicador)</MenuItem>
                    <MenuItem value="resolution">Por Resolución Exacta</MenuItem>
                  </Select>
                </FormControl>

                {upscaleMode === 'factor' ? (
                  <Box>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 1 }}>
                      <Typography variant="body2" color="text.secondary">Upscale Factor</Typography>
                      <Typography variant="body2" fontWeight="bold" color="primary.main">{globalFactor}x</Typography>
                    </Box>
                    <Slider 
                      value={globalFactor} 
                      min={2} max={10} step={1} 
                      onChange={(e, val) => setGlobalFactor(val)} 
                      valueLabelDisplay="auto"
                      marks
                    />
                  </Box>
                ) : (
                  <FormControl fullWidth size="small">
                    <InputLabel>Target Resolution</InputLabel>
                    <Select value={targetResolution} label="Target Resolution" onChange={(e) => setTargetResolution(e.target.value)}>
                      <MenuItem value="720p">720p (HD)</MenuItem>
                      <MenuItem value="1080p">1080p (FHD)</MenuItem>
                      <MenuItem value="1440p">1440p (2K)</MenuItem>
                      <MenuItem value="4k">4K (UHD)</MenuItem>
                      <MenuItem value="8k">8K</MenuItem>
                    </Select>
                  </FormControl>
                )}
              </Stack>
            </Grid>

            {/* Formato y Calidad */}
            <Grid item xs={12} md={6}>
              <Typography variant="overline" color="text.secondary" sx={{ display: 'block', mb: 2 }}>
                Calidad y Formato
              </Typography>
              <Stack spacing={3}>
                <Box>
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 1 }}>
                    <Typography variant="body2" color="text.secondary" sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                      Noise Scale
                      <Tooltip title="Nivel de ruido agregado para generar más detalles. Valores bajos (0.1) son sutiles y recomendados.">
                        <InfoOutlined fontSize="small" color="action" />
                      </Tooltip>
                    </Typography>
                    <Typography variant="body2" fontWeight="bold" color="primary.main">{noiseScale}</Typography>
                  </Box>
                  <Slider 
                    value={noiseScale} 
                    min={0} max={1} step={0.05} 
                    onChange={(e, val) => setNoiseScale(val)} 
                    valueLabelDisplay="auto"
                  />
                </Box>

                <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} alignItems={{ xs: 'flex-start', sm: 'center' }} justifyContent="space-between">
                  <FormControl sx={{ minWidth: 200 }} size="small">
                    <InputLabel>Formato de Salida</InputLabel>
                    <Select value={outputFormat} label="Formato de Salida" onChange={(e) => setOutputFormat(e.target.value)}>
                      <MenuItem value="png">PNG (Máxima calidad)</MenuItem>
                      <MenuItem value="jpeg">JPEG</MenuItem>
                      <MenuItem value="webp">WebP</MenuItem>
                    </Select>
                  </FormControl>

                  <FormControlLabel 
                    control={<Switch color="primary" checked={globalPreserveAlpha} onChange={e => setGlobalPreserveAlpha(e.target.checked)} />} 
                    label={
                      <Typography variant="body2" sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                        Preservar Alfa
                        <Tooltip title="Fuerza a restaurar la transparencia original después del upscale si la imagen es PNG.">
                          <InfoOutlined fontSize="small" color="action" />
                        </Tooltip>
                      </Typography>
                    }
                    sx={{ m: 0 }}
                  />
                </Stack>
              </Stack>
            </Grid>
          </Grid>
        </Box>
      </Card>

      <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 2, mb: 3 }}>
        {files.some(f => f.status === 'done') && (
          <Button 
            variant="contained" 
            color="success" 
            disabled={isZipping || isProcessing} 
            onClick={handleDownloadAll} 
            startIcon={isZipping ? <CircularProgress size={20} color="inherit" /> : <Download />}
            size="large"
          >
            {isZipping ? 'Comprimiendo ZIP...' : `Descargar Todas (${files.filter(f => f.status === 'done').length} ZIP)`}
          </Button>
        )}
        <Button variant="contained" color="primary" disabled={files.length === 0 || isProcessing} onClick={handleStartBatch} size="large">
          {isProcessing ? 'Procesando...' : 'Iniciar Upscale Lote'}
        </Button>
      </Box>

      <Grid container spacing={3}>
        {files.map((item, index) => (
          <Grid item xs={12} sm={6} md={4} lg={3} key={index}>
            <Card sx={{ position: 'relative' }}>
              <Box sx={{ position: 'relative', paddingTop: '100%', bgcolor: 'rgba(0,0,0,0.2)' }}>
                <CardMedia
                  component="img"
                  src={item.resultUrl || item.previewUrl}
                  sx={{ position: 'absolute', top: 0, left: 0, width: '100%', height: '100%', objectFit: 'contain' }}
                />
                
                {/* Botón de eliminar (solo si no está procesando/terminado) */}
                {item.status === 'idle' && (
                  <IconButton 
                    size="small" 
                    onClick={() => removeFile(index)}
                    sx={{ position: 'absolute', top: 4, right: 4, bgcolor: 'rgba(0,0,0,0.5)', color: 'white', '&:hover': { bgcolor: 'error.main' } }}
                  >
                    <Close fontSize="small" />
                  </IconButton>
                )}

                {item.status === 'loading' && (
                  <Box sx={{ position: 'absolute', top: 0, left: 0, width: '100%', height: '100%', bgcolor: 'rgba(0,0,0,0.7)', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', p: 2, textAlign: 'center' }}>
                    <CircularProgress sx={{ mb: 2 }} />
                    <Typography variant="body2" color="white">{item.statusMsg}</Typography>
                  </Box>
                )}

                {item.status === 'error' && (
                  <Box sx={{ position: 'absolute', top: 0, left: 0, width: '100%', height: '100%', bgcolor: 'rgba(211,47,47,0.9)', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', p: 2, textAlign: 'center' }}>
                    <Typography variant="body2" color="white" fontWeight="bold">Upscale Fallido</Typography>
                    <Typography variant="caption" color="white" sx={{ mt: 1, wordBreak: 'break-word' }}>{item.statusMsg}</Typography>
                  </Box>
                )}
              </Box>
              <CardContent sx={{ pb: 1 }}>
                <Typography variant="body2" noWrap title={item.file.name}>{item.file.name}</Typography>
                <Typography variant="caption" color="text.secondary">
                  {item.origW}x{item.origH} &rarr; <Box component="strong" sx={{ color: 'primary.main' }}>{upscaleMode === 'factor' ? `${item.origW * globalFactor}x${item.origH * globalFactor}` : targetResolution}</Box>
                </Typography>
              </CardContent>
              <CardActions sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                {item.status === 'done' && (
                  <Button size="small" variant="outlined" startIcon={<Download />} onClick={() => handleDownload(item)}>Guardar</Button>
                )}
              </CardActions>
            </Card>
          </Grid>
        ))}
      </Grid>
    </Box>
  );
}
