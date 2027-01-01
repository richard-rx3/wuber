-- SPDX-License-Identifier: GPL-3.0-only
-- Shared by the RX3 suites. A fresh install asks for a layout before anything
-- else, so most suites start past that question. layout="ask" keeps it.
return function(H,layout)
    local new=H.NewWorld
    H.NewWorld=function(...)
        local w=new(...)
        local add=w.addClient
        w.addClient=function(self,name,opts,...)
            local c=add(self,name,opts,...)
            local db=c and c.W and c.W.db
            if db and not db.layout and layout~="ask" then db.layout=layout or "phone" end
            return c
        end
        return w
    end
    return H
end
