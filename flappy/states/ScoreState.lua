--[[
    ScoreState Class
    Author: Colton Ogden
    cogden@cs50.harvard.edu

    A simple state used to display the player's score before they
    transition back into the play state. Transitioned to from the
    PlayState when they collide with a Pipe.
]]

ScoreState = Class{__includes = BaseState}

--[[
    When we enter the score state, we expect to receive the score
    from the play state so we know what to render to the State.
]]
function ScoreState:enter(params)
    self.score = params.score
end

function ScoreState:update(dt)
    -- go back to play if enter is pressed (or mouse click)
    if love.keyboard.wasPressed('enter') or love.keyboard.wasPressed('return') 
    or love.mouse.wasPressed(1) then
        gStateMachine:change('countdown')
    end
end

function ScoreState:render()
    -- simply render the score to the middle of the screen
    love.graphics.setFont(flappyFont)
    love.graphics.printf('Oof! You lost!', 0, 64, VIRTUAL_WIDTH, 'center')

    love.graphics.setFont(mediumFont)
    love.graphics.printf('Score: ' .. tostring(self.score), 0, 100, VIRTUAL_WIDTH, 'center')

    love.graphics.printf('Press Enter to Play Again!', 0, 130, VIRTUAL_WIDTH, 'center')

    -- Render different medals based on score
    if self.score == 0 then
        love.graphics.printf('Sorry, no medal for you!', 0, 160, VIRTUAL_WIDTH, 'center')
    elseif self.score < 3 then
        love.graphics.printf('You got a bronze medal!', 0, 160, VIRTUAL_WIDTH, 'center')
        love.graphics.draw(gTextures['medalbronze'], VIRTUAL_WIDTH / 2 - 16, 180)
    elseif self.score < 5 then
        love.graphics.printf('You got a silver medal!', 0, 160, VIRTUAL_WIDTH, 'center')
        love.graphics.draw(gTextures['medalsilver'], VIRTUAL_WIDTH / 2 - 16, 180)
    else
        love.graphics.printf('You got a gold medal!', 0, 160, VIRTUAL_WIDTH, 'center')
        love.graphics.draw(gTextures['medalgold'], VIRTUAL_WIDTH / 2 - 16, 180)
    end
end