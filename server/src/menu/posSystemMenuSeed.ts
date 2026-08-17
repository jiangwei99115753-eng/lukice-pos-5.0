import seedRows from './posSystemMenuSeed.json';

export type PosMenuSeedRow = {
  group: string;
  category: string;
  name: string;
  price: string;
  code: string;
  note?: string;
  imageUrl?: string;
  sortOrder?: string;
  active?: string;
  deleted?: string;
  groupCode?: string;
  categoryCode?: string;
  version?: string;
};

/** Same catalog as 4.0 `MenuSeed.gs` / `POS_SYSTEM_MENU_SEED`. */
export const POS_SYSTEM_MENU_SEED = seedRows as PosMenuSeedRow[];
