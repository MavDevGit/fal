import React, { useState, useRef } from 'react';
import { Box, Typography, Button, Grid, Card, CardMedia, CardContent, CardActions, CircularProgress, IconButton } from '@mui/material';
import { CloudUpload, Download, Close } from '@mui/icons-material';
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

export default function ToolBackgroundRemover() {
  const [files, setFiles] = useState([]);
  const [isProcessing, setIsProcessing] = useState(false);
  const [isZipping, setIsZipping] = useState(false);
  const fileInputRef = useRef(null);

  const handleFileSelect = async (event) => {
    const selectedFiles = Array.from(event.target.files).filter(f => f.type.startsWith('image/'));
    
    const fileData = selectedFiles.map(file => ({
      file,
      previewUrl: URL.createObjectURL(file),
      status: 'idle',
      resultUrl: null,
      statusMsg: ''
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
      updateFileStatus(index, 'loading', 'Iniciando Bria RMBG...');

      const result = await fal.subscribe("fal-ai/bria/background/remove", {
        input: {
          image_url: dataUrl
        },
        logs: true,
        onQueueUpdate: (update) => {
          if (update.status === "IN_PROGRESS") updateFileStatus(index, 'loading', 'Recortando Fondo...');
          if (update.status === "COMPLETED") updateFileStatus(index, 'loading', 'Descargando...');
        }
      });

      const finalUrl = result.data.image.url;
      updateFileStatus(index, 'done', 'Completado', finalUrl);
    } catch (error) {
      console.error("Background Removal Error:", error);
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
      // Output is always transparent PNG
      a.download = `nobg_${item.file.name.replace(/\.[^/.]+$/, "")}.png`;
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
        
        const cleanName = item.file.name.replace(/\.[^/.]+$/, "");
        const filename = `nobg_${cleanName}_${idx + 1}.png`;
        
        zip.file(filename, blob);
      }));

      const content = await zip.generateAsync({ type: 'blob' });
      const localUrl = URL.createObjectURL(content);
      const a = document.createElement('a');
      a.href = localUrl;
      a.download = `nobg_batch_${Date.now()}.zip`;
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
        <Typography variant="body2" color="text.secondary">Elimina el fondo con calidad profesional</Typography>
        <input type="file" multiple hidden ref={fileInputRef} onChange={handleFileSelect} accept="image/*" />
      </Box>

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
          {isProcessing ? 'Procesando...' : 'Iniciar Eliminación de Fondos'}
        </Button>
      </Box>

      <Grid container spacing={3}>
        {files.map((item, index) => (
          <Grid item xs={12} sm={6} md={4} lg={3} key={index}>
            <Card sx={{ position: 'relative' }}>
              <Box sx={{ position: 'relative', paddingTop: '100%', backgroundImage: 'url("data:image/svg+xml,%3Csvg width=\'10\' height=\'10\' viewBox=\'0 0 10 10\' xmlns=\'http://www.w3.org/2000/svg\'%3E%3Crect width=\'10\' height=\'10\' fill=\'%23121212\'/%3E%3Crect width=\'5\' height=\'5\' fill=\'%231e1e2f\'/%3E%3Crect x=\'5\' y=\'5\' width=\'5\' height=\'5\' fill=\'%231e1e2f\'/%3E%3C/svg%3E")' }}>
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
                    <Typography variant="body2" color="white" fontWeight="bold">Recorte Fallido</Typography>
                    <Typography variant="caption" color="white" sx={{ mt: 1, wordBreak: 'break-word' }}>{item.statusMsg}</Typography>
                  </Box>
                )}
              </Box>
              <CardContent sx={{ pb: 1 }}>
                <Typography variant="body2" noWrap title={item.file.name}>{item.file.name}</Typography>
              </CardContent>
              <CardActions sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                {item.status === 'done' && (
                  <Button size="small" variant="outlined" startIcon={<Download />} onClick={() => handleDownload(item)}>Guardar PNG</Button>
                )}
              </CardActions>
            </Card>
          </Grid>
        ))}
      </Grid>
    </Box>
  );
}
