--[[
    CS50 2D
    Breakout Remake

    -- PlayState Class --

    Author: Colton Ogden
    cogden@cs50.harvard.edu

    Represents the state of the game in which we are actively playing;
    player should control the paddle, with the ball actively bouncing between
    the bricks, walls, and the paddle. If the ball goes below the paddle, then
    the player should lose one point of health and be taken either to the Game
    Over screen if at 0 health or the Serve screen otherwise.
]]

PlayState = Class{__includes = BaseState}

--[[
    We initialize what's in our PlayState via a state table that we pass between
    states as we go from playing to serving.
]]
function PlayState:enter(params)
    self.paddle = params.paddle
    self.bricks = params.bricks
    self.health = params.health
    self.score = params.score
    self.highScores = params.highScores

    -- put ball in a table to allow for multiple balls
    self.balls = {params.ball}
    self.level = params.level

    -- active powerups in play
    self.powerups = {}

    self.recoverPoints = params.recoverPoints
    self.paddleGrowPoints = params.paddleGrowPoints

    -- give ball random starting velocity
    self.balls[1].dx = math.random(-200, 200)
    self.balls[1].dy = math.random(-50, -60)
end

function PlayState:update(dt)
    if self.paused then
        if love.keyboard.wasPressed('space') then
            self.paused = false
            gSounds['pause']:play()
        else
            return
        end
    elseif love.keyboard.wasPressed('space') then
        self.paused = true
        gSounds['pause']:play()
        return
    end

    -- update positions based on velocity
    self.paddle:update(dt)

    -- update all the balls in play
    for k, current_ball in pairs(self.balls) do
        current_ball:update(dt)

        if current_ball:collides(self.paddle) then
            -- raise ball above paddle in case it goes below it, then reverse dy
            current_ball.y = self.paddle.y - 8
            current_ball.dy = -current_ball.dy

            --
            -- tweak angle of bounce based on where it hits the paddle
            --

            local isPaddleMovingLeft = self.paddle.dx < 0
            local isPaddleMovingRight = self.paddle.dx > 0
            local paddleCenter = self.paddle.x + self.paddle.width / 2

            -- adjustable values for the feel of bounce speed/angle
            local startingBounceDX = 50
            local bounceAngleMultiplier = 8

            -- if we hit the paddle on its left side while moving left...
            if current_ball.x < paddleCenter and isPaddleMovingLeft then
                local ballOffset = paddleCenter - current_ball.x
                current_ball.dx = -startingBounceDX - bounceAngleMultiplier * ballOffset

            -- else if we hit the paddle on its right side while moving right...
            elseif current_ball.x > paddleCenter and isPaddleMovingRight then
                local ballOffset = current_ball.x - paddleCenter
                current_ball.dx = startingBounceDX + bounceAngleMultiplier * ballOffset
            end

            gSounds['paddle-hit']:play()
        end

        -- detect collision across all bricks with the ball
        for k, brick in pairs(self.bricks) do

            -- only check collision if we're in play
            if brick.inPlay and current_ball:collides(brick) then

                -- add to score
                self.score = self.score + (brick.tier * 200 + brick.color * 25)

                -- trigger the brick's hit function, which removes it from play
                brick:hit()

                -- check if we have any locked bricks in play
                -- we should not generate key powerup if there are no locked bricks in play
                -- HACK a bit ugly, a loop-in-a-loop-in-a-loop..., but it works for now
                local lockedBrickExists = false
                for k, b in pairs(self.bricks) do
                    if b.locked and b.inPlay then
                        lockedBrickExists = true
                        break
                    end
                end

                local powerupChance = math.random(1, 15)

                -- generate random powerup when a brick is hit
                if powerupChance == 1 then
                    -- spawn extra ball (skin 9)
                    table.insert(self.powerups, Powerup(brick.x, brick.y, 9))
                elseif powerupChance == 2 and lockedBrickExists then
                    -- spawn the key (skin 10) if locked brick exists in play
                    table.insert(self.powerups, Powerup(brick.x, brick.y, 10))
                end

                -- if we have enough points, recover a point of health
                if self.score > self.recoverPoints then
                    -- can't go above 3 health
                    self.health = math.min(3, self.health + 1)

                    -- multiply recover points by 2
                    self.recoverPoints = math.min(100000, self.recoverPoints * 2)

                    -- play recover sound effect
                    gSounds['recover']:play()
                end

                 -- if we have enough points, grow the paddle
                if self.score > self.paddleGrowPoints then
                    self.paddle:grow()

                    -- new threshold to reach before growing again
                    self.paddleGrowPoints = self.paddleGrowPoints * 2

                    -- play a sound to let the player know they leveled up their paddle
                    gSounds['recover']:play()
                end

                -- go to our victory screen if there are no more bricks left
                if self:checkVictory() then
                    gSounds['victory']:play()

                    gStateMachine:change('victory', {
                        level = self.level,
                        paddle = self.paddle,
                        health = self.health,
                        score = self.score,
                        highScores = self.highScores,
                        ball = self.balls[1], -- only keep the first active ball for the victory/serve state
                        recoverPoints = self.recoverPoints,
                        paddleGrowPoints = self.paddleGrowPoints
                    })
                end

                --
                -- collision code for bricks
                --
                -- we check to see how much we overlap on the brick between X and Y axes;
                -- the delta between the centers of the brick and ball will help us pinpoint
                -- which side, and then how far in the ball has overlapped will determine
                -- whether to prioritize a Y bounce or an X bounce

                local BALL_RADIUS = 4
                local BRICK_W, BRICK_H = brick.width, brick.height

                -- centers of X and Y of our brick and ball
                local cxB, cyB = brick.x + BRICK_W / 2, brick.y + BRICK_H / 2
                local cxb, cyb = current_ball.x + BALL_RADIUS, current_ball.y + BALL_RADIUS

                -- signed collision offsets between brick and ball
                local ox = cxB - cxb
                local oy = cyB - cyb

                -- penetration depth of the ball on X and Y;
                -- add half-extents of brick and ball, then subtract
                -- amount of overlap on that axis; the higher penetration
                -- depth is the prioritized collision and axis of bounce
                local px = BRICK_W / 2 + BALL_RADIUS - math.abs(ox)
                local py = BRICK_H / 2 + BALL_RADIUS - math.abs(oy)

                if px < py then
                    current_ball.dx = -current_ball.dx
                    current_ball.x = current_ball.x + (ox > 0 and -px or px)
                else
                    current_ball.dy = -current_ball.dy
                    current_ball.y = current_ball.y + (oy > 0 and -py or py)
                end

                -- slightly scale the y velocity to speed up the game, capping at +- 150
                if math.abs(current_ball.dy) < 150 then
                    current_ball.dy = current_ball.dy * 1.02
                end

                -- only allow colliding with one brick, for corners
                break
            end
        end

        -- if ball goes below bounds, revert to serve state and decrease health
        if current_ball.y >= VIRTUAL_HEIGHT then

            -- remove the ball
            table.remove(self.balls, k)
            gSounds['powerup-lost']:play()

            -- check to see if we have any balls left; if not, we either go to game over or serve depending on health
            if #self.balls == 0 then
                self.health = self.health - 1
                gSounds['hurt']:play()

                -- shrink paddle when health is lost
                self.paddle:shrink()

                if self.health == 0 then
                    gStateMachine:change('game-over', {
                        score = self.score,
                        highScores = self.highScores
                    })
                else
                    gStateMachine:change('serve', {
                        paddle = self.paddle,
                        bricks = self.bricks,
                        health = self.health,
                        score = self.score,
                        highScores = self.highScores,
                        level = self.level,
                        recoverPoints = self.recoverPoints,
                        paddleGrowPoints = self.paddleGrowPoints
                    })
                end
            end -- end balls-left check
        end
    end -- end for-loop balls

    -- for rendering particle systems
    for k, brick in pairs(self.bricks) do
        brick:update(dt)
    end

    -- for updating powerups
    for p, powerup in pairs(self.powerups) do
        powerup:update(dt)
        -- check collision with paddle
        if powerup:collides(self.paddle) then
            gSounds['powerup']:play()
            powerup.inPlay = false
            
            -- apply powerup effect based on skin
            if powerup.skin == 9 then
                -- extra balls powerup
                local newBall = Ball(math.random(7))
                newBall.x = self.paddle.x + self.paddle.width / 2 - 2
                newBall.y = self.paddle.y - 8
                newBall.dx = math.random(-200, 200)
                newBall.dy = math.random(-50, -60)
                table.insert(self.balls, newBall)
                newBall = Ball(math.random(7))
                newBall.x = self.paddle.x + self.paddle.width / 2 - 2
                newBall.y = self.paddle.y - 8
                newBall.dx = math.random(-200, 200)
                newBall.dy = math.random(-50, -60)
                table.insert(self.balls, newBall)
            elseif powerup.skin == 10 then
                -- key powerup, unlock all locked bricks in play
                for k, brick in pairs(self.bricks) do
                    if brick.locked then
                        brick.locked = false
                        -- upgrade the brick to the highest tier and color
                        brick.tier = 3
                        brick.color = 5
                    end
                end
            end
        end
        -- clean up powerups
        if not powerup.inPlay then
            table.remove(self.powerups, p)
        end
    end

    if love.keyboard.wasPressed('escape') then
        love.event.quit()
    end
end

function PlayState:render()
    -- render bricks
    for k, brick in pairs(self.bricks) do
        brick:render()
    end

    -- render all particle systems
    for k, brick in pairs(self.bricks) do
        brick:renderParticles()
    end

    -- render powerups
    for p, powerup in pairs(self.powerups) do
        powerup:render()
    end

    self.paddle:render()

    -- render all the balls in play
    for k, ball in pairs(self.balls) do
        ball:render()
    end

    renderScore(self.score)
    renderHealth(self.health)

    -- pause text, if paused
    if self.paused then
        love.graphics.setFont(gFonts['large'])
        love.graphics.printf("PAUSED", 0, VIRTUAL_HEIGHT / 2 - 16, VIRTUAL_WIDTH, 'center')
    end
end

function PlayState:checkVictory()
    for k, brick in pairs(self.bricks) do
        if brick.inPlay then
            return false
        end
    end

    return true
end
