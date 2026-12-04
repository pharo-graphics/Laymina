"
I check the values that the criteria give to bids and how an `LmBidRanking` weighs them.
"
Class {
	#name : 'LmBidRankingTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Advisor-Tests',
	#package : 'Laymina-Advisor-Tests'
}

{ #category : 'private' }
LmBidRankingTest >> bidFit: aFit cost: aCost [

	^ LmLayoutBid
		  name: #grid
		  layout: LmGridLayout new
		  fit: aFit
		  cost: aCost
]

{ #category : 'tests' }
LmBidRankingTest >> testFitCriterionIsTheFitOfTheBid [

	self assert: (LmFitCriterion new valueOf: (self bidFit: 0.7 cost: 1000)) equals: 0.7
]

{ #category : 'tests' }
LmBidRankingTest >> testRankingByFitIgnoresTheCost [

	self assert: (LmBidRanking byFit valueOf: (self bidFit: 0.7 cost: 1000000000)) equals: 0.7
]

{ #category : 'tests' }
LmBidRankingTest >> testRankingIsTheWeightedMeanOfItsCriteria [

	| ranking |
	ranking := LmBidRanking new
		           weigh: LmFitCriterion new by: 3;
		           weigh: LmSpeedCriterion new by: 1;
		           yourself.
	self assert: (ranking valueOf: (self bidFit: 4 / 5 cost: LmSpeedCriterion new referenceCost)) equals: 3 * (4 / 5) + (1 / 2) / 4
]

{ #category : 'tests' }
LmBidRankingTest >> testSpeedCriterionDecreasesWithTheCost [

	self assert:
		(LmSpeedCriterion new valueOf: (self bidFit: 0.5 cost: 100)) > (LmSpeedCriterion new valueOf: (self bidFit: 0.5 cost: 10000000))
]

{ #category : 'tests' }
LmBidRankingTest >> testSpeedCriterionIsAHalfAtTheReferenceCost [

	self assert: (LmSpeedCriterion new valueOf: (self bidFit: 0.5 cost: LmSpeedCriterion new referenceCost)) equals: 1 / 2
]

{ #category : 'tests' }
LmBidRankingTest >> testSpeedCriterionIsOneForAFreeBid [

	self assert: (LmSpeedCriterion new valueOf: (self bidFit: 0.5 cost: 0)) equals: 1
]
