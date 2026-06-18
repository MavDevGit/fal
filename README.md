# Fal.ai Studio

![React](https://img.shields.io/badge/react-%2320232a.svg?style=for-the-badge&logo=react&logoColor=%2361DAFB)
![Vite](https://img.shields.io/badge/vite-%23646CFF.svg?style=for-the-badge&logo=vite&logoColor=white)
![MUI](https://img.shields.io/badge/MUI-%230081CB.svg?style=for-the-badge&logo=mui&logoColor=white)

Fal.ai Studio es una aplicación web moderna construida con React, Vite y Material-UI que proporciona una interfaz gráfica para interactuar con los potentes modelos de inteligencia artificial de [fal.ai](https://fal.ai).

## 🚀 Características

- **Image Upscaler**: Mejora la resolución y calidad de las imágenes (utilizando modelos como SeedVR).
- **Background Remover**: Elimina el fondo de las imágenes automáticamente utilizando el modelo Bria RMBG 2.0.
- **Gestión de API Key integrada**: Ingresa y guarda tu API Key de Fal.ai directamente desde la interfaz de usuario de forma segura (se almacena localmente en el navegador).
- **Soporte de Temas**: Interfaz con modo claro y oscuro, recordando la preferencia del usuario.
- **Diseño Responsivo**: Experiencia de usuario pulida y moderna gracias a Material-UI.

## 🛠️ Tecnologías Utilizadas

- **Frontend Framework**: React 19
- **Build Tool**: Vite
- **UI Library**: Material-UI (MUI) v9
- **API Client**: `@fal-ai/client`

## ⚙️ Requisitos Previos

- Node.js (se recomienda la versión LTS más reciente)
- Una cuenta en [fal.ai](https://fal.ai) para obtener tu API Key.

## 📦 Instalación

1. Clona este repositorio:
   ```bash
   git clone https://github.com/MavDevGit/fal.git
   cd fal
   ```

2. Instala las dependencias:
   ```bash
   npm install
   ```

3. (Opcional) Configura tus variables de entorno locales creando un archivo `.env` basado en `.env.example`:
   ```bash
   cp .env.example .env
   ```
   Agrega tu `FAL_KEY` al archivo `.env` si prefieres no ingresarla en la interfaz.

## 🚀 Uso

### Desarrollo

Para iniciar el servidor de desarrollo con recarga en caliente (Hot Module Replacement):
```bash
npm run dev
```

### Producción

Para compilar la aplicación para producción:
```bash
npm run build
```

Para previsualizar la compilación de producción de Vite:
```bash
npm run preview
```

Para iniciar un servidor de producción en el puerto `8081` (usando `serve`):
```bash
npm run start:prod
```

## 🔐 Configuración de la API Key

Cuando abras la aplicación por primera vez, verás un campo en la barra superior para ingresar tu API Key de Fal.ai. Al ingresarla y hacer clic en "Guardar", la clave se almacenará en el `localStorage` de tu navegador para futuras sesiones.

## 📄 Licencia

ISC
