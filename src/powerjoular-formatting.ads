--
--  Copyright (c) 2020-2026, Adel Noureddine.
--  All rights reserved. This program and the accompanying materials
--  are made available under the terms of the
--  GNU General Public License v3.0 only (GPL-3.0-only)
--  which accompanies this distribution, and is available at:
--  https://www.gnu.org/licenses/gpl-3.0.en.html
--
--  Author : Adel Noureddine
--

package PowerJoular.Formatting is

    -- Value in plain digits, with Decimals digits after the dot, instead of the exponent notation Ada uses by default
    function Image (Value : in Long_Float; Decimals : in Natural) return String;

end PowerJoular.Formatting;
