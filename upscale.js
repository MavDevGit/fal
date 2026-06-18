import { fal } from "@fal-ai/client";
import fs from "fs";
import path from "path";
import dotenv from "dotenv";

dotenv.config();

if (!process.env.FAL_KEY) {
  console.error("Error: Por favor, configura tu FAL_KEY en el archivo .env");
  process.exit(1);
}

const inputDir = path.join(process.cwd(), "input");
const outputDir = path.join(process.cwd(), "output");

// Crear carpetas si no existen
if (!fs.existsSync(inputDir)) {
  fs.mkdirSync(inputDir, { recursive: true });
}
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

async function getBase64DataURI(filePath) {
  const ext = path.extname(filePath).toLowerCase();
  let mimeType = "image/jpeg";
  if (ext === ".png") mimeType = "image/png";
  else if (ext === ".webp") mimeType = "image/webp";
  else if (ext === ".gif") mimeType = "image/gif";

  const data = await fs.promises.readFile(filePath);
  const base64 = data.toString("base64");
  return `data:${mimeType};base64,${base64}`;
}

async function upscaleImage(fileName) {
  const inputPath = path.join(inputDir, fileName);
  console.log(`[${fileName}] Preparando...`);

  try {
    const dataUrl = await getBase64DataURI(inputPath);

    console.log(`[${fileName}] Iniciando upscale con seedvr2...`);
    // Puedes ajustar los parámetros según la documentación de fal.ai
    const result = await fal.subscribe("fal-ai/seedvr/upscale/image", {
      input: {
        image_url: dataUrl,
        upscale_factor: 2, // Puedes cambiar el factor a 2, 4, etc.
        upscale_mode: "factor",
        output_format: "png"
      },
      logs: true,
      onQueueUpdate: (update) => {
        if (update.status === "IN_PROGRESS" && update.logs) {
          update.logs.map((log) => log.message).forEach(msg => console.log(`[${fileName}] ${msg}`));
        }
      }
    });

    const outUrl = result.data.image.url;
    console.log(`[${fileName}] ¡Upscale completado! Descargando resultado...`);
    
    const response = await fetch(outUrl);
    const arrayBuffer = await response.arrayBuffer();
    const buffer = Buffer.from(arrayBuffer);
    
    const originalNameWithoutExt = fileName.substring(0, fileName.lastIndexOf('.')) || fileName;
    const outFileName = `upscaled_${originalNameWithoutExt}.png`;
    const outputPath = path.join(outputDir, outFileName);
    await fs.promises.writeFile(outputPath, buffer);
    console.log(`[${fileName}] Guardado exitosamente en: ${outputPath}`);

  } catch (error) {
    console.error(`[${fileName}] Error durante el upscale:`, error.message);
  }
}

async function main() {
  const files = await fs.promises.readdir(inputDir);
  const imageFiles = files.filter(f => /\.(jpg|jpeg|png|webp)$/i.test(f));

  if (imageFiles.length === 0) {
    console.log("No se encontraron imágenes en la carpeta 'input'. Por favor, añade algunas y vuelve a ejecutar.");
    return;
  }

  console.log(`Se encontraron ${imageFiles.length} imágenes. Iniciando procesamiento en lote...`);

  // Ejecuta todas las imágenes concurrentemente ("al mismo tiempo")
  await Promise.all(imageFiles.map(file => upscaleImage(file)));

  console.log("¡Todo el procesamiento ha terminado!");
}

main();
