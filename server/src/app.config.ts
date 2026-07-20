import config from "@colyseus/tools";
import type { Request, Response } from "express";
import { MedievalRoom } from "./rooms/MedievalRoom.js";

export default config({
  initializeGameServer: (gameServer) => {
    gameServer.define("medieval_td", MedievalRoom);
  },
  initializeExpress: (app) => {
    app.get("/", (_req: Request, res: Response) => {
      res.send("Medieval TD — servidor de juego en pie.");
    });
  },
});
