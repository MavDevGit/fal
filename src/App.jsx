import React, { useState, useEffect, useMemo } from 'react';
import { Box, Drawer, List, ListItem, ListItemButton, ListItemIcon, ListItemText, Typography, AppBar, Toolbar, TextField, Button, Snackbar, Alert, ThemeProvider, createTheme, CssBaseline, IconButton } from '@mui/material';
import { AutoFixHigh, Wallpaper, VpnKey, Brightness4, Brightness7 } from '@mui/icons-material';
import { fal } from '@fal-ai/client';

import ToolUpscaler from './components/ToolUpscaler';
import ToolBackgroundRemover from './components/ToolBackgroundRemover';
import ToolOutpainting from './components/ToolOutpainting';

const drawerWidth = 280;

export default function App() {
  const [activeTool, setActiveTool] = useState('upscaler');
  const [apiKey, setApiKey] = useState('');
  const [geminiApiKey, setGeminiApiKey] = useState('');
  const [snackMessage, setSnackMessage] = useState('');
  
  // Theme state
  const [mode, setMode] = useState(() => {
    return localStorage.getItem('theme_mode') || 'dark';
  });

  const theme = useMemo(
    () =>
      createTheme({
        palette: {
          mode,
          primary: {
            main: '#00A76F', // Minimal Theme Primary
            dark: '#007867',
            light: '#5BE584',
            contrastText: '#FFFFFF',
          },
          background: {
            default: mode === 'dark' ? '#161C24' : '#F9FAFB',
            paper: mode === 'dark' ? '#212B36' : '#FFFFFF',
          },
          divider: mode === 'dark' ? 'rgba(145, 158, 171, 0.24)' : 'rgba(145, 158, 171, 0.24)',
          text: {
            primary: mode === 'dark' ? '#FFFFFF' : '#212B36',
            secondary: mode === 'dark' ? '#919EAB' : '#637381',
          }
        },
        shape: {
          borderRadius: 16,
        },
        components: {
          MuiCssBaseline: {
            styleOverrides: {
              body: {
                backgroundColor: mode === 'dark' ? '#161C24' : '#F9FAFB',
                color: mode === 'dark' ? '#FFFFFF' : '#212B36',
              },
              '*::-webkit-scrollbar': {
                width: '8px',
                height: '8px',
              },
              '*::-webkit-scrollbar-track': {
                background: 'transparent',
              },
              '*::-webkit-scrollbar-thumb': {
                background: mode === 'dark' ? 'rgba(145, 158, 171, 0.48)' : 'rgba(145, 158, 171, 0.48)',
                borderRadius: '8px',
              },
              '*::-webkit-scrollbar-thumb:hover': {
                background: mode === 'dark' ? 'rgba(145, 158, 171, 0.8)' : 'rgba(145, 158, 171, 0.8)',
              },
            },
          },
          MuiCard: {
            styleOverrides: {
              root: {
                backgroundImage: 'none',
                boxShadow: mode === 'dark' 
                  ? '0 0 2px 0 rgba(0, 0, 0, 0.2), 0 12px 24px -4px rgba(0, 0, 0, 0.12)' 
                  : '0 0 2px 0 rgba(145, 158, 171, 0.2), 0 12px 24px -4px rgba(145, 158, 171, 0.12)',
                borderRadius: '16px',
                position: 'relative',
                zIndex: 0,
                border: 'none',
              },
            },
          },
          MuiAppBar: {
            styleOverrides: {
              root: {
                boxShadow: 'none',
                borderBottom: 'none',
                backgroundImage: 'none',
                backdropFilter: 'blur(6px)',
                WebkitBackdropFilter: 'blur(6px)',
                backgroundColor: mode === 'dark' ? 'rgba(22, 28, 36, 0.8)' : 'rgba(249, 250, 251, 0.8)',
              },
            },
          },
          MuiDrawer: {
            styleOverrides: {
              paper: {
                borderRight: `1px dashed ${mode === 'dark' ? 'rgba(145, 158, 171, 0.24)' : 'rgba(145, 158, 171, 0.24)'}`,
                backgroundImage: 'none',
                backgroundColor: mode === 'dark' ? 'rgba(22, 28, 36, 0.9)' : 'rgba(255, 255, 255, 0.9)',
                backdropFilter: 'blur(6px)',
                WebkitBackdropFilter: 'blur(6px)',
              },
            },
          },
          MuiButton: {
            styleOverrides: {
              root: {
                textTransform: 'none',
                fontWeight: 700,
                borderRadius: '8px',
                padding: '6px 16px',
                boxShadow: 'none',
                '&:hover': {
                  boxShadow: 'none',
                }
              },
              containedPrimary: {
                boxShadow: mode === 'dark' ? '0 8px 16px 0 rgba(0, 167, 111, 0.24)' : '0 8px 16px 0 rgba(0, 167, 111, 0.24)',
                '&:hover': {
                  boxShadow: 'none',
                  backgroundColor: '#007867',
                },
              },
            },
          },
          MuiTextField: {
            styleOverrides: {
              root: {
                '& .MuiOutlinedInput-root': {
                  borderRadius: '8px',
                  '& fieldset': {
                    borderColor: mode === 'dark' ? 'rgba(145, 158, 171, 0.24)' : 'rgba(145, 158, 171, 0.32)',
                  },
                  '&:hover fieldset': {
                    borderColor: mode === 'dark' ? '#FFFFFF' : '#212B36',
                  },
                  '&.Mui-focused fieldset': {
                    borderColor: '#00A76F',
                  }
                },
              },
            },
          },
          MuiListItemButton: {
            styleOverrides: {
              root: {
                borderRadius: '8px',
                margin: '0 8px',
                padding: '8px 12px',
                '&.Mui-selected': {
                  backgroundColor: mode === 'dark' ? 'rgba(0, 167, 111, 0.16)' : 'rgba(0, 167, 111, 0.16)',
                  color: '#00A76F',
                  '& .MuiListItemIcon-root': {
                    color: '#00A76F',
                  },
                  '&:hover': {
                    backgroundColor: mode === 'dark' ? 'rgba(0, 167, 111, 0.24)' : 'rgba(0, 167, 111, 0.24)',
                  }
                },
              },
            },
          },
          MuiListItemIcon: {
            styleOverrides: {
              root: {
                minWidth: '36px',
              }
            }
          }
        },
        typography: {
          fontFamily: '"Public Sans", sans-serif',
          fontWeightRegular: 400,
          fontWeightMedium: 500,
          fontWeightBold: 700,
          h5: {
            fontWeight: 700,
            lineHeight: 1.5,
          },
          h6: {
            fontWeight: 700,
            lineHeight: 1.55,
          },
          button: {
            fontWeight: 700,
            lineHeight: 24 / 14,
            textTransform: 'none',
          }
        },
      }),
    [mode]
  );

  const toggleColorMode = () => {
    setMode((prevMode) => {
      const newMode = prevMode === 'light' ? 'dark' : 'light';
      localStorage.setItem('theme_mode', newMode);
      return newMode;
    });
  };

  useEffect(() => {
    const savedKey = localStorage.getItem('fal_api_key');
    if (savedKey) {
      setApiKey(savedKey);
      fal.config({ credentials: savedKey });
    }
    const savedGeminiKey = localStorage.getItem('gemini_api_key');
    if (savedGeminiKey) {
      setGeminiApiKey(savedGeminiKey);
    }
  }, []);

  const handleSaveKey = () => {
    if (apiKey.trim()) {
      localStorage.setItem('fal_api_key', apiKey.trim());
      fal.config({ credentials: apiKey.trim() });
    }
    if (geminiApiKey.trim()) {
      localStorage.setItem('gemini_api_key', geminiApiKey.trim());
    }
    setSnackMessage('API Keys guardadas correctamente.');
  };

  const renderTool = () => {
    switch (activeTool) {
      case 'upscaler':
        return <ToolUpscaler />;
      case 'bg_remover':
        return <ToolBackgroundRemover />;
      case 'outpainting':
        return <ToolOutpainting />;
      default:
        return <ToolUpscaler />;
    }
  };

  return (
    <ThemeProvider theme={theme}>
      <CssBaseline />
      <Box sx={{ display: 'flex', height: '100vh' }}>
        <AppBar position="fixed" sx={{ width: `calc(100% - ${drawerWidth}px)`, ml: `${drawerWidth}px`, color: 'text.primary' }}>
          <Toolbar sx={{ justifyContent: 'space-between' }}>
            <Typography variant="h6" noWrap component="div">
              {activeTool === 'upscaler' ? 'SeedVR2 Upscaler' : 'Bria Background Remover'}
            </Typography>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
              <IconButton sx={{ ml: 1 }} onClick={toggleColorMode} color="inherit">
                {theme.palette.mode === 'dark' ? <Brightness7 /> : <Brightness4 />}
              </IconButton>
              <VpnKey color="action" />
            <TextField 
              size="small" 
              type="password" 
              placeholder="fal.ai API Key" 
              value={apiKey}
              onChange={(e) => setApiKey(e.target.value)}
              sx={{ width: 140 }}
            />
            <TextField 
              size="small" 
              type="password" 
              placeholder="Gemini API Key" 
              value={geminiApiKey}
              onChange={(e) => setGeminiApiKey(e.target.value)}
              sx={{ width: 140 }}
            />
            <Button variant="contained" color="primary" onClick={handleSaveKey}>Guardar</Button>
          </Box>
        </Toolbar>
      </AppBar>

      <Drawer
        sx={{
          width: drawerWidth,
          flexShrink: 0,
          '& .MuiDrawer-paper': {
            width: drawerWidth,
            boxSizing: 'border-box',
          },
        }}
        variant="permanent"
        anchor="left"
      >
        <Box sx={{ p: 3 }}>
          <Typography variant="h5" fontWeight="bold" color="primary">
            Fal.ai Studio
          </Typography>
        </Box>
        <List>
          <ListItem disablePadding>
            <ListItemButton selected={activeTool === 'upscaler'} onClick={() => setActiveTool('upscaler')}>
              <ListItemIcon><AutoFixHigh color={activeTool === 'upscaler' ? 'primary' : 'inherit'} /></ListItemIcon>
              <ListItemText primary="Image Upscaler" secondary="SeedVR2" />
            </ListItemButton>
          </ListItem>
          <ListItem disablePadding>
            <ListItemButton selected={activeTool === 'bg_remover'} onClick={() => setActiveTool('bg_remover')}>
              <ListItemIcon><Wallpaper color={activeTool === 'bg_remover' ? 'primary' : 'inherit'} /></ListItemIcon>
              <ListItemText primary="Background Remover" secondary="Bria RMBG 2.0" />
            </ListItemButton>
          </ListItem>
          <ListItem disablePadding>
            <ListItemButton selected={activeTool === 'outpainting'} onClick={() => setActiveTool('outpainting')}>
              <ListItemIcon><AutoFixHigh color={activeTool === 'outpainting' ? 'primary' : 'inherit'} /></ListItemIcon>
              <ListItemText primary="Image Outpainting" secondary="Kontext Max" />
            </ListItemButton>
          </ListItem>
        </List>
      </Drawer>

      <Box component="main" sx={{ flexGrow: 1, p: 3, mt: 8, bgcolor: 'background.default', overflowY: 'auto' }}>
        {renderTool()}
      </Box>

        <Snackbar open={!!snackMessage} autoHideDuration={3000} onClose={() => setSnackMessage('')}>
          <Alert severity="success" sx={{ width: '100%' }}>
            {snackMessage}
          </Alert>
        </Snackbar>
      </Box>
    </ThemeProvider>
  );
}
