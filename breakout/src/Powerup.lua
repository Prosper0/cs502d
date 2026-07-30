Powerup = Class{}

function Powerup:init(x, y, skin)
    self.x = x
    self.y = y

    self.width = 16
    self.height = 16

    -- descent speed
    self.dy = 50

    -- powerup graphic to use
    self.skin = skin

    self.inPlay = true
end

function Powerup:collides(target)
    if self.x < target.x + target.width and
       self.x + self.width > target.x and
       self.y < target.y + target.height and
       self.y + self.height > target.y then
        return true
    end

    return false
end

function Powerup:update(dt)
    self.y = self.y + self.dy * dt

    if self.y > VIRTUAL_HEIGHT then
        self.inPlay = false
    end
end

function Powerup:render()
    if self.inPlay then
        love.graphics.draw(gTextures['main'], gFrames['powerups'][self.skin],
            self.x, self.y)
    end
end