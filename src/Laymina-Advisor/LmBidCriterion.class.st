"
I am one thing a user may care about when choosing a layout: I give a bid a value between 0 (worst) and 1 (best) from its facts (`valueOf:`). An `LmBidRanking` weighs several of us.

## Examples

```
LmSpeedCriterion instanceDefault
```

## Design Rationale

- **One criterion, one class**, so that a ranking is built by choosing criteria and weights, and a new criterion (interaction, measured crossings, distance to a goal extent) is added without changing the others.
- **Values between 0 and 1**, so that criteria compare whatever the unit of the fact they read.

## Usage

1. Code that builds an `LmBidRanking` creates us (`new`) and gives us with a weight (`weigh:by:`).
2. `LmBidRanking>>valueOf:` asks each of us `valueOf:` for a bid.
3. We keep no state; one instance serves any number of rankings.
"
Class {
	#name : 'LmBidCriterion',
	#superclass : 'Object',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmBidCriterion class >> instanceDefault [
	"A criterion of my kind, inherited by every criterion."

	<sampleInstance>
	^ self new
]

{ #category : 'evaluating' }
LmBidCriterion >> valueOf: aBid [
	"Answer how good aBid is for me, between 0 (worst) and 1 (best)."

	^ self subclassResponsibility
]
